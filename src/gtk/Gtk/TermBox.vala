/*
 * TermBox.vala
 *
 * Copyright 2017 Tony George <teejeetech@gmail.com>
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
 * MA 02110-1301, USA.
 *
 *
 */


using Gtk;
using Gee;

using TeeJee.Logging;
using TeeJee.FileSystem;
using TeeJee.JsonHelper;
using TeeJee.ProcessHelper;
using TeeJee.GtkHelper;
using TeeJee.System;
using TeeJee.Misc;

public class TermBox : Gtk.Box {

	private Vte.Terminal term;
	private Pid child_pid;
	private bool cancelled = false;
	private bool is_running = false;
	private bool spawn_pending = false;
	private Gee.ArrayList<string> pending_commands = new Gee.ArrayList<string>();
	private Gee.ArrayList<bool> pending_newlines = new Gee.ArrayList<bool>();
	private Gee.ArrayList<bool> pending_exit_signals = new Gee.ArrayList<bool>();

	private bool bash_initialized = false;
	private int last_status = -1;
	private string pending_status_path = "";
	
	private Gtk.Window window;

	public const int DEF_FONT_SIZE = 11;
	public const string DEF_COLOR_FG = "#DCDCDC";
	public const string DEF_COLOR_BG = "#2C2C2C";

	public signal void shell_exited();
	public signal void shell_start_failed(string message);
	
	public signal void child_exited();
	
	public TermBox(Gtk.Window _window){
		//base(Gtk.Orientation.VERTICAL, 6); // issue with vala
		Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0); // work-around

		margin = 0;
		spacing = 0;
		
		window = _window;
		
		init_ui();
	}

	private void init_ui(){

		log_debug("TermBox: init_ui()");

		//scrolled
		var scrolled = new Gtk.ScrolledWindow(null, null);
		scrolled.set_shadow_type(ShadowType.ETCHED_IN);
		scrolled.expand = true;
		scrolled.hscrollbar_policy = PolicyType.AUTOMATIC;
		scrolled.vscrollbar_policy = PolicyType.AUTOMATIC;
		this.add(scrolled);

		//terminal
		term = new Vte.Terminal();
		term.child_exited.connect((status)=>{
			is_running = false;
			spawn_pending = false;
			pending_commands.clear();
			pending_newlines.clear();
			pending_exit_signals.clear();
			bash_initialized = false;
			child_pid = 0;
			if (pending_status_path.length > 0){ FileUtils.unlink(pending_status_path); pending_status_path = ""; }
			last_status = -1;
			child_exited();
			shell_exited();
		});
		term.expand = true;
		term.set_size_request(320,180);
		scrolled.add(term);
		
		term.input_enabled = true;
		term.backspace_binding = Vte.EraseBinding.AUTO;
		term.cursor_blink_mode = Vte.CursorBlinkMode.SYSTEM;
		term.cursor_shape = Vte.CursorShape.UNDERLINE;
		term.allow_bold = false;

		term.scroll_on_keystroke = false;
		term.scroll_on_output = false;
		term.scrollback_lines = 100000;

		var fontdesc = Pango.FontDescription.from_string("liberation mono,droid sans mono,ubuntu mono,monospace regular 10");

		set_font_desc(fontdesc);
		
		set_color_foreground("#EEEEEC");
		
		set_color_background("#2E3436");


	}

	// Read the existing VTE scrollback without sending commands to the shell.
	public string read_session_log() throws Error {
		var stream = new MemoryOutputStream.resizable();
		if (!term.write_contents_sync(stream, Vte.WriteFlags.DEFAULT, null)){
			throw new IOError.FAILED(_("Could not read terminal output"));
		}
		// MemoryOutputStream is not automatically NUL-terminated.
		uint8[] terminator = {0};
		size_t written;
		stream.write_all(terminator, out written);
		stream.close();
		return ((string) stream.get_data()).make_valid();
	}

	// Keep the terminal in the desktop user's session. Individual system
	// operations already invoke pkexec explicitly.
	public bool shell_running { get { return is_running && child_pid > 0; } }
	public bool shell_starting { get { return spawn_pending; } }

	public void start_shell(){
		if (is_running || spawn_pending){ return; }
		string shell_path = cmd_exists("bash") ? get_cmd_path("bash") : get_cmd_path("sh");
		string[] argv = {shell_path};
		// Keep startup distinct from readiness: no input is sent until VTE
		// has supplied a valid child PID and attached the PTY.
		spawn_pending = true;
		term.spawn_async(
			Vte.PtyFlags.DEFAULT,
			Environment.get_home_dir(),
			argv,
			Environ.get(),
			GLib.SpawnFlags.SEARCH_PATH,
			null,
			-1,
			null,
			(terminal, pid, error) => {
				spawn_pending = false;
				if (error != null || pid <= 0){
					is_running = false;
					child_pid = 0;
					string message = error != null ? error.message : _("Failed to start terminal shell");
					log_error(message);
					pending_commands.clear();
					pending_newlines.clear();
					pending_exit_signals.clear();
					shell_start_failed(message);
					child_exited();
					shell_exited();
					return;
				}
				child_pid = pid;
				is_running = true;
				bash_initialized = false;
				init_bash();
				reset();
				while (pending_commands.size > 0){
					string command = pending_commands.get(0);
					bool newline = pending_newlines.get(0);
					bool signal_child_exit = pending_exit_signals.get(0);
					pending_commands.remove_at(0);
					pending_newlines.remove_at(0);
					pending_exit_signals.remove_at(0);
					feed_command(command, newline, signal_child_exit);
				}
			}
		);
	}

	public void init_bash(){

		if (bash_initialized || !is_running){ return; }

		//string cmd = """PS1='\[\033[01;93m\]\$ \[\033[00m\]'""";

		string cmd = """PS1='\[\033[01;32m\]\t \[\033[01;93m\]\$ \[\033[00m\]'""";

		//if (as_admin){
			//cmd = cmd.replace("""\$""", """\#""");
		//}

		feed_command(cmd);

		bash_initialized = true;
	}

	public void exit_shell(){
		cancelled = true;
		feed_command("exit");
	}

	public void restart_shell(){
		if (is_running){ exit_shell(); }
		else { start_shell(); }
	}

	public void terminate_child(){
		cancelled = true;
		if (child_pid > 0){ process_quit(child_pid); }
	}

	public bool has_running_process {
		get{
			if (!is_running || child_pid <= 0){ return false; }
			var children = get_process_children(child_pid);
			return (children.length > 0);
		}
	}

	public int get_status(){ return last_status; }

	public int get_child_pid() {
		return child_pid;
	}

	public void feed_command(string command, bool newline = true, bool signal_child_exit = false){
		
		if (spawn_pending){
			pending_commands.add(command);
			pending_newlines.add(newline);
			pending_exit_signals.add(signal_child_exit);
			return;
		}
		if (!shell_running){ return; }
		string cmd = command;
		string status_path = "";
		if (signal_child_exit){
			last_status = -1;
			try{
				int fd = FileUtils.open_tmp("aptcarry-status-XXXXXX", out status_path);
				Posix.close(fd);
				pending_status_path = status_path;
				cmd = command.strip();
				if (!cmd.has_suffix(";")){ cmd += ";"; }
				cmd = "{ " + cmd + " }; printf '%s\\n' \"$?\" >| " + Shell.quote(status_path);
			} catch (Error e){ log_error(e.message); child_exited(); return; }
		}

		if (newline){
			cmd = "%s\n".printf(cmd);
		}

		
		
		#if VTE_291_OLD
		
		term.feed_child(cmd, -1);

		#else

		term.feed_child(cmd.data);
		
		#endif

		if (signal_child_exit){
			int idle = 0;
			Timeout.add(350, ()=>{
				if (pending_status_path != status_path){ return false; }
				string value = file_read(status_path).strip();
				int code = -1;
				if (value.length > 0 && int.try_parse(value, out code)){
					last_status = code;
				} else {
					// If ps is unavailable, wait for the marker or terminal exit rather than guessing that a running command stopped.
					idle = !cmd_exists("ps") || has_running_process ? 0 : idle + 1;
					if (is_running && idle < 12){ return true; }
					last_status = -1;
				}
				FileUtils.unlink(status_path);
				pending_status_path = "";
				child_exited();
				return false;
			});
		}
	}

	public void refresh(){

		log_debug("TermBox: refresh()");
		
		if (this.visible && !is_running){
			start_shell();
		}
	}

	public void change_directory(string dir_path){

		log_debug("TermBox: change_directory()");

		feed_command("cd '%s'".printf(escape_single_quote(dir_path)));
	}

	private void show_running_process_message(){
		// TODO: Add check to ignore background process
		gtk_messagebox(_("Terminal is busy"),_("This action cannot be executed while a process is running"), window, true);
	}

	public void copy(){

		log_debug("TermBox: copy()");
		
		term.copy_primary();

		Gdk.Display display = this.get_display ();
		var clipboard = Gtk.Clipboard.get_for_display (display, Gdk.SELECTION_PRIMARY);
		string txt = clipboard.wait_for_text();
		if (txt != null){
			clipboard = Gtk.Clipboard.get_for_display (display, Gdk.SELECTION_CLIPBOARD);
			clipboard.set_text(txt, -1);
		}
	}

	public void paste(){

		log_debug("TermBox: paste()");
		
		Gdk.Display display = this.get_display ();
		Gtk.Clipboard clipboard = Gtk.Clipboard.get_for_display (display, Gdk.SELECTION_CLIPBOARD);
		string txt = clipboard.wait_for_text();
		if (txt != null){
			feed_command(txt, false);
		}
	}

	public void reset(){

		log_debug("TermBox: reset()");

		feed_command("tput reset");
	}

	public void open_settings(){

		log_debug("TermBox: open_settings()");

		feed_command("fish_config");
	}

	public void set_font_size(int size_pts){
		term.font_desc = Pango.FontDescription.from_string("normal %d".printf(size_pts));
	}

	public void set_font_desc(Pango.FontDescription font_desc){
		term.set_font(font_desc);
	}

	public void set_color_foreground(string color){

		log_debug("TermBox: set_color_foreground(): %s".printf(color));
		
		var rgba = Gdk.RGBA();
		rgba.parse(color);
		term.set_color_foreground(rgba);
	}
	
	public void set_color_background(string color){
		
		log_debug("TermBox: set_color_background(): %s".printf(color));
		
		var rgba = Gdk.RGBA();
		rgba.parse(color);
		term.set_color_background(rgba);
	}

	public void set_defaults(){
		set_font_size(DEF_FONT_SIZE);
		set_color_foreground(DEF_COLOR_FG);
		set_color_background(DEF_COLOR_BG);
	}

	public void chroot_current(){
		
		feed_command("sudo polo-chroot $(pwd)");
	}

	public void chroot(string path){

		var cmd = "sudo polo-chroot '%s' \n".printf(
			//App.term_enable_network ? "--enable-network" : "",
			//App.term_enable_gui ? "--enable-gui" : "",
			escape_single_quote(path));
		
		feed_command(cmd);
	}
}


/*
 * MainWindow.vala
 *
 * Copyright 2012-2017 Tony George <teejeetech@gmail.com>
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
using TeeJee.System;
using TeeJee.Misc;
using TeeJee.GtkHelper;
using TeeJee.GtkHelper;

public class MainWindow : Window {
	
	private Box vbox_main;
	private Gtk.Paned pane;
	private Gtk.Box sidebar;
	private Gtk.ListBox navigation;
	private Gtk.SearchEntry nav_search;
	private Gtk.Box overview_page;
	private Gtk.Box history_page;
	private Gtk.Box progress_page;
	private Gtk.Label storage_label;
	private Gtk.Label recent_operation;
	private Gtk.Label source_label;
	private Gtk.ProgressBar storage_usage;
	private Gtk.Label operation_label;
	private Gtk.Label status_label;
	private Gtk.ProgressBar progress_bar;
	private Gtk.TextView history_view;
	private Gtk.TextView generations_view;
	private Gtk.ComboBoxText log_filter;
	private Gtk.SearchEntry log_search;
	private bool operation_active = false;
	private uint workspace_refresh_timer = 0;
	private string operation_title = "";
	private string history_text = "";
	private Gtk.Stack stack;
	
	private string current_child;
	private bool switch_to_terminal;
	private bool show_action_result_on_exit;
	private bool refresh_on_exit;
	
	private int window_width = 900;
	private int window_height = 700;

	private GeneralBox box_general;
	private InstallerBox box_inst;
	private SettingsBox box_all;
	private PackageManager mgr_pkg;
	private RepoManager mgr_repo;
	private PackageCacheManager mgr_cache;
	private UserManager mgr_users;
	private GroupManager mgr_groups;
	private UserHomeManager mgr_home;
	private MountManager mgr_mounts;
	private DconfManager mgr_dconf;
	private CronManager mgr_cron;
	private ThemeManager mgr_themes;
	private ThemeManager mgr_icons;
	private FontManager mgr_fonts;
	private FilesManager mgr_files;
	private ScriptManager mgr_scripts;
	private TermBox term;
	private Gtk.Box logs_page;
	private Gtk.TextView logs_view;
	
	private string pages = "overview general all history progress installer repos cache packages users groups home mounts dconf cron icons themes fonts files scripts console logs";

	public signal void mode_changed();

	public signal void guimode_changed();
	
	public signal void term_action_complete();

	private const Gtk.TargetEntry[] targets = {
		{ "text/uri-list", 0, 0}
	};
	
	public MainWindow() {
		
		title = AppName + " v" + AppVersion;
		window_position = WindowPosition.CENTER;
		resizable = true;
		destroy.connect (Gtk.main_quit);
		icon = get_app_icon(16);

		//vbox_main
		vbox_main = new Gtk.Box(Orientation.VERTICAL, 6);
		//vbox_main.margin = 6;
		window_width = int.max(760, App.load_param_int(ConfigParam.WINDOW_WIDTH, 960));
		window_height = int.max(540, App.load_param_int(ConfigParam.WINDOW_HEIGHT, 720));
		set_default_size(window_width, window_height);
		// Wayland compositors own window placement; restore coordinates only on X11.
		if (Gdk.Display.get_default().get_type().name().contains("X11")){
			int x = App.load_param_int(ConfigParam.WINDOW_X, -1);
			int y = App.load_param_int(ConfigParam.WINDOW_Y, -1);
			var display = Gdk.Display.get_default();
			bool position_on_monitor = false;
			// -1 is the unset first-run position; keep GTK's centering default.
			if (x >= 0 && y >= 0){
				for (int i = 0; i < display.get_n_monitors(); i++){
				var monitor = display.get_monitor(i);
				if (monitor == null){ continue; }
				Gdk.Rectangle geometry;
				monitor.get_geometry(out geometry);
				// Restore when any part of the saved window intersects this
				// monitor; a valid window may span adjacent displays.
				if (x < geometry.x + geometry.width && x + window_width > geometry.x
					&& y < geometry.y + geometry.height && y + window_height > geometry.y){
					position_on_monitor = true;
					break;
				}
			}
			}
			if (position_on_monitor){
				window_position = WindowPosition.NONE;
				move(x, y);
			}
		}
		delete_event.connect(()=>{
			if (operation_active){
				gtk_messagebox(_("Operation running"), _("Wait for the current command to finish before closing AptCarry. Use the terminal to respond to prompts."), this, false);
				return true;
			}
			int w, h; get_size(out w, out h);
			App.save_param(ConfigParam.WINDOW_WIDTH, w.to_string());
			App.save_param(ConfigParam.WINDOW_HEIGHT, h.to_string());
			if (Gdk.Display.get_default().get_type().name().contains("X11")){
				int x, y; get_position(out x, out y);
				App.save_param(ConfigParam.WINDOW_X, x.to_string());
				App.save_param(ConfigParam.WINDOW_Y, y.to_string());
			}
			return false;
		});
		this.add(vbox_main);

		check_aptcarry_version();

		init_ui();
		key_press_event.connect((event)=>{
			if ((event.state & Gdk.ModifierType.CONTROL_MASK) == 0){ return false; }
			if (event.keyval == Gdk.Key.f && !operation_active){ nav_search.grab_focus(); return true; }
			if (event.keyval == Gdk.Key.l){ show_page("logs"); return true; }
			if (event.keyval == Gdk.Key.o && !operation_active){ show_page("overview"); return true; }
			if (event.keyval == Gdk.Key.b && !operation_active){ show_page("backup"); return true; }
			if (event.keyval == Gdk.Key.r && !operation_active){ show_page("restore"); return true; }
			return false;
		});

		// events -----------------------------

		attach_drag_drop_handlers();

		mode_changed.connect(on_mode_changed);

		guimode_changed.connect(on_guimode_changed);

		// initialize --------------------------

		guimode_changed();
		//on_guimode_changed();
		
		show_all();

		Timeout.add(100, ()=>{

			term.shell_exited.connect(on_term_shell_exited);
			term.shell_start_failed.connect((message)=>{
				gtk_messagebox(_("Terminal unavailable"), message, this, false);
			});
			
			term.start_shell();

			guimode_changed();

			return false;
		});
		// The upstream paid-version promotion is not applicable to this fork.
	}

	private void on_term_shell_exited(){
		// Closing the terminal or declining authorization must not close GTK.
		sidebar.sensitive = true;
	}

	private void attach_drag_drop_handlers(){
		Gtk.drag_dest_set (this,Gtk.DestDefaults.ALL, targets, Gdk.DragAction.COPY);
		drag_data_received.connect(on_drag_data_received);
	}

	private void on_drag_data_received (Gdk.DragContext drag_context, int x, int y, Gtk.SelectionData data, uint info, uint time) {

		int count = 0;

        foreach(string uri in data.get_uris()){
			
			string file = uri.replace("file://","").replace("file:/","");
			file = Uri.unescape_string (file);

			if (file.has_suffix(".deb")){
				App.copy_deb_file(file);
				count++;
			}
		}

		if (count > 0){
			string msg = _("DEB files were copied to backup location.");
			gtk_messagebox(_("Files Copied"),msg,this,false);
		}

        Gtk.drag_finish (drag_context, true, false, time);
    }

	private void check_aptcarry_version(){

		if (!cmd_exists("aptcarry") || !cmd_exists("pkexec")){

			string txt = _("AptCarry Not Installed");
			
			string msg = "%s\n".printf(
				_("The console application or pkexec is missing. Install both AptCarry components and PolicyKit using the native package or source installation guide.")
			);

			gtk_messagebox(txt, msg, this, true);
			exit(1);
		}
		
		string std_out, std_err;
		int status = exec_sync("aptcarry --version-cli", out std_out, out std_err);
		string aptcarry_cli_version = std_out.strip();

		int version_required = int.parse(AptCarryVersionRequired.replace(".",""));

		int version_found = 0;

		if (aptcarry_cli_version.length > 0){
			version_found = int.parse(aptcarry_cli_version.replace(".",""));
		}
		else{
			aptcarry_cli_version = "Unknown";
		}

		if (status != 0 || version_required != version_found){
			
			string txt = _("Version Mismatch");
			
			string msg = "%s\n\n%s: %s\n\n%s: %s\n".printf(
				_("Please install the latest version of 'aptcarry'."),
				_("Required"), AptCarryVersionRequired,
				_("Found"), aptcarry_cli_version
			);

			gtk_messagebox(txt, msg, this, true);
			exit(1);
		}
	}

	private void init_ui(){

		var toolbar = new Gtk.Box(Orientation.HORIZONTAL, 6);
		toolbar.margin = 8;
		var icon_image = new Gtk.Image.from_pixbuf(get_app_icon(32));
		toolbar.pack_start(icon_image, false, false, 0);
		var brand = new Gtk.Label("<b>AptCarry</b>");
		brand.use_markup = true;
		toolbar.pack_start(brand, false, false, 0);
		var toolbar_space = new Gtk.Label("");
		toolbar.pack_start(toolbar_space, true, true, 0);
		var progress_button = new Gtk.Button.with_label(_("Progress"));
		progress_button.clicked.connect(()=>{ show_page("progress"); });
		toolbar.pack_start(progress_button, false, false, 0);
		var terminal_button = new Gtk.Button.with_label(_("Terminal"));
		terminal_button.clicked.connect(()=>{ show_page("console"); });
		toolbar.pack_start(terminal_button, false, false, 0);
		var log_button = new Gtk.Button.with_label(_("Logs"));
		log_button.clicked.connect(()=>{ show_page("logs"); });
		toolbar.pack_start(log_button, false, false, 0);
		vbox_main.pack_start(toolbar, false, false, 0);
		pane = new Gtk.Paned(Gtk.Orientation.HORIZONTAL);
		//pane.margin = 6;
		vbox_main.pack_start(pane, true, true, 0);

		sidebar = new Gtk.Box(Orientation.VERTICAL, 6);
		sidebar.set_size_request(185,-1);
		nav_search = new Gtk.SearchEntry();
		nav_search.placeholder_text = _("Find a category");
		nav_search.set_tooltip_text(_("Search navigation (Ctrl+F)"));
		nav_search.get_accessible().set_name(_("Search navigation"));
		nav_search.margin = 6;
		sidebar.pack_start(nav_search, false, false, 0);
		navigation = new Gtk.ListBox();
		navigation.selection_mode = Gtk.SelectionMode.SINGLE;
		var nav_scroll = new Gtk.ScrolledWindow(null, null);
		nav_scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC);
		nav_scroll.add(navigation);
		sidebar.pack_start(nav_scroll, true, true, 0);
		pane.pack1(sidebar, false, false);
		navigation.set_filter_func((row)=>{
			return nav_search.text.strip().length == 0 ||
				page_title(row.name).casefold().contains(nav_search.text.casefold()) ||
				row.name.contains(nav_search.text.down());
		});
		nav_search.search_changed.connect(()=>{ navigation.invalidate_filter(); });
		navigation.row_activated.connect((row)=>{ show_page(row.name); });

		stack = new Gtk.Stack();
		stack.set_transition_duration(100);
		stack.set_hhomogeneous(false);
		stack.set_vhomogeneous(false);
        stack.set_transition_type(Gtk.StackTransitionType.SLIDE_UP_DOWN);
        stack.expand = true;
		pane.pack2(stack, true, true); //resize, shrink

		pane.wide_handle = false;
		
		stack.notify["visible-child-name"].connect(()=>{
			foreach (var child in navigation.get_children()){
				var row = child as Gtk.ListBoxRow;
				if (row != null && (row.name == stack.visible_child_name || (stack.visible_child_name == "all" && row.name == (App.mode == Mode.RESTORE ? "restore" : "backup")))){ navigation.select_row(row); break; }
			}
		});

		// init classes ---------------------------------
		
		box_general = new GeneralBox(this);

		box_inst = new InstallerBox(this);

		box_all = new SettingsBox(this);

		mgr_repo = new RepoManager(this);

		mgr_cache = new PackageCacheManager(this);

		mgr_pkg = new PackageManager(this);

		mgr_users = new UserManager(this);

		mgr_groups = new GroupManager(this);

		mgr_home = new UserHomeManager(this);

		mgr_mounts = new MountManager(this);

		mgr_dconf = new DconfManager(this);

		mgr_cron = new CronManager(this);

		mgr_icons = new ThemeManager(this, "icons");

		mgr_themes = new ThemeManager(this, "themes");

		mgr_fonts = new FontManager(this);

		mgr_files = new FilesManager(this);

		mgr_scripts = new ScriptManager(this);

		term = new TermBox(this);
		term.expand = true;

		init_logs_page();
		init_workspace();
		status_label = new Gtk.Label(_("Ready") + " — " + AppVersion);
		status_label.xalign = 0;
		status_label.margin = 8;
		vbox_main.pack_end(status_label, false, false, 0);
	}

	private string page_title(string name){
		switch (name){
		case "overview": return _("Overview");
		case "all": return _("Selected categories");
		case "backup": return _("Backup");
		case "restore": return _("Restore");
		case "history": return _("History");
		case "progress": return _("Progress");
		case "general": return _("Preferences");
		case "installer": return _("Installer");
		case "repos": return _("Repositories");
		case "cache": return _("Package cache");
		case "packages": return _("Packages");
		case "users": return _("Users");
		case "groups": return _("Groups");
		case "home": return _("Home files");
		case "mounts": return _("Mount entries");
		case "dconf": return _("Dconf settings");
		case "cron": return _("Cron jobs");
		case "icons": return _("Icons");
		case "themes": return _("Themes");
		case "fonts": return _("Fonts");
		case "files": return _("Custom files");
		case "scripts": return _("Scripts");
		case "console": return _("Terminal");
		case "logs": return _("Logs");
		default: return name;
		}
	}

	private string page_group(string name){
		if (name == "overview" || name == "all" || name == "backup" || name == "restore" || name == "history" || name == "progress"){ return _("Workspace"); }
		if (name == "general" || name == "console" || name == "logs"){ return _("Tools"); }
		return _("Categories");
	}

	private void rebuild_navigation(){
		foreach (var child in navigation.get_children()){ navigation.remove(child); }
		foreach (string name in new string[] {"overview","backup","restore","history","progress","repos","cache","packages","users","groups","home","mounts","dconf","cron","icons","themes","fonts","files","scripts","installer","general","console","logs"}){
			if (name != "backup" && name != "restore" && stack.get_child_by_name(name) == null){ continue; }
			var row = new Gtk.ListBoxRow();
			row.name = name;
			var label = new Gtk.Label(page_title(name));
			label.xalign = 0;
			label.margin = 8;
			row.add(label);
			navigation.add(row);
		}
		navigation.set_header_func((row, before)=>{
			if (before == null || page_group(row.name) != page_group(before.name)){
				var heading = new Gtk.Label(page_group(row.name));
				heading.xalign = 0;
				heading.margin = 6;
				heading.get_style_context().add_class("dim-label");
				row.set_header(heading);
				heading.show();
			} else { row.set_header(null); }
		});
		navigation.show_all();
		foreach (var child in navigation.get_children()){
			var row = child as Gtk.ListBoxRow;
			if (row != null && (row.name == stack.visible_child_name || (stack.visible_child_name == "all" && row.name == (App.mode == Mode.RESTORE ? "restore" : "backup")))){ navigation.select_row(row); break; }
		}
	}

	private void show_page(string name){
		if (operation_active && name != "progress" && name != "console" && name != "logs"){ return; }
		if (name == "backup" || name == "restore"){ start_workflow(name == "restore"); return; }
		if (stack.get_child_by_name(name) == null){ return; }
		stack.visible_child_name = name;
		load_selected_page();
	}

	private Gtk.Label section_title(string text){
		var label = new Gtk.Label("");
		label.set_markup("<span size='x-large' weight='bold'>" + Markup.escape_text(text) + "</span>");
		label.xalign = 0;
		return label;
	}

	private Gtk.Box workspace_box(){
		var box = new Gtk.Box(Orientation.VERTICAL, 12);
		box.margin = 20;
		return box;
	}

	private void start_workflow(bool restoring){
		if (operation_active){ return; }
		box_general.select_operation(restoring);
		if (App.basepath.length == 0 || !dir_exists(App.basepath)){
			box_general.choose_backup_location();
			if (App.basepath.length == 0 || !dir_exists(App.basepath)){ show_page("general"); return; }
		}
		if (!check_backup_folder()){ return; }
		show_page("all");
	}

	private void init_workspace(){
		overview_page = workspace_box();
		overview_page.pack_start(section_title(_("System overview")), false, false, 0);
		var host = new Gtk.Label(App.distro.dist_full_name + " — " + App.distro.dist_type_name);
		host.xalign = 0;
		host.wrap = true;
		overview_page.pack_start(host, false, false, 0);
		var backend = new Gtk.Label(App.distro.has_package_backend() ? _("Package backend") + ": " + App.distro.package_manager : _("Non-package migration only"));
		backend.xalign = 0;
		overview_page.pack_start(backend, false, false, 0);
		var actions = new Gtk.Box(Orientation.HORIZONTAL, 12);
		var backup = new Gtk.Button.with_mnemonic(_("Create _backup"));
		backup.set_tooltip_text(_("Start guided backup (Ctrl+B)"));
		backup.get_style_context().add_class("suggested-action");
		backup.clicked.connect(()=>{ start_workflow(false); });
		actions.pack_start(backup, true, true, 0);
		var restore = new Gtk.Button.with_mnemonic(_("_Restore backup"));
		restore.set_tooltip_text(_("Start guided restore (Ctrl+R)"));
		restore.clicked.connect(()=>{ start_workflow(true); });
		actions.pack_start(restore, true, true, 0);
		overview_page.pack_start(actions, false, false, 0);
		var storage = new Gtk.Frame(_("Backup location"));
		storage_label = new Gtk.Label("");
		storage_label.margin = 12;
		storage_label.wrap = true;
		storage_label.xalign = 0;
		var storage_content = new Gtk.Box(Orientation.VERTICAL, 8);
		storage_content.margin = 8;
		storage_content.pack_start(storage_label, false, false, 0);
		storage_usage = new Gtk.ProgressBar();
		storage_usage.show_text = true;
		storage_usage.no_show_all = true;
		storage_content.pack_start(storage_usage, false, false, 0);
		storage.add(storage_content);
		overview_page.pack_start(storage, false, false, 0);
		source_label = new Gtk.Label("");
		source_label.wrap = true;
		source_label.xalign = 0;
		overview_page.pack_start(source_label, false, false, 0);
		recent_operation = new Gtk.Label("");
		recent_operation.wrap = true;
		recent_operation.xalign = 0;
		overview_page.pack_start(recent_operation, false, false, 0);
		var location = new Gtk.Button.with_label(_("Choose location and preferences"));
		location.clicked.connect(()=>{ show_page("general"); });
		overview_page.pack_start(location, false, false, 0);
		var recent = new Gtk.Button.with_label(_("View operation history"));
		recent.clicked.connect(()=>{ show_page("history"); });
		overview_page.pack_start(recent, false, false, 0);

		history_page = workspace_box();
		history_page.pack_start(section_title(_("History")), false, false, 0);
		var note = new Gtk.Label(_("Recent GUI operation results on this computer (not a verification of archive contents)."));
		note.wrap = true; note.xalign = 0;
		history_page.pack_start(note, false, false, 0);
		history_view = new Gtk.TextView();
		history_view.editable = false; history_view.wrap_mode = Gtk.WrapMode.WORD_CHAR;
		var hs = new Gtk.ScrolledWindow(null,null); hs.add(history_view);
		history_page.pack_start(hs, true, true, 0);
		history_page.pack_start(new Gtk.Label(_("Home generations at selected location (read-only)")), false, false, 0);
		generations_view = new Gtk.TextView();
		generations_view.editable = false; generations_view.wrap_mode = Gtk.WrapMode.WORD_CHAR;
		var gs = new Gtk.ScrolledWindow(null,null); gs.add(generations_view);
		history_page.pack_start(gs, true, true, 0);
		var refresh = new Gtk.Button.with_label(_("Refresh history and storage"));
		refresh.clicked.connect(refresh_workspace);
		history_page.pack_start(refresh, false, false, 0);
		history_text = App.load_param(ConfigParam.UI_HISTORY, "");

		progress_page = workspace_box();
		progress_page.pack_start(section_title(_("Operation progress")), false, false, 0);
		operation_label = new Gtk.Label(_("No operation in progress"));
		operation_label.xalign = 0; operation_label.wrap = true;
		progress_page.pack_start(operation_label, false, false, 0);
		progress_bar = new Gtk.ProgressBar();
		progress_bar.get_accessible().set_name(_("Current operation progress"));
		progress_page.pack_start(progress_bar, false, false, 0);
		var progress_note = new Gtk.Label(_("Progress is indeterminate until the command returns. Use the terminal for live output, prompts and authorization."));
		progress_note.xalign = 0; progress_note.wrap = true;
		progress_page.pack_start(progress_note, false, false, 0);
		var terminal = new Gtk.Button.with_label(_("Open terminal"));
		terminal.clicked.connect(()=>{ show_page("console"); });
		progress_page.pack_start(terminal, false, false, 0);
		var logs = new Gtk.Button.with_label(_("View detailed logs"));
		logs.clicked.connect(()=>{ show_page("logs"); });
		progress_page.pack_start(logs, false, false, 0);
		refresh_workspace();
	}

	public string storage_summary(){
		if (App.basepath.strip().length == 0 || !dir_exists(App.basepath)){ return _("Select an existing backup directory."); }
		try{
			var info = File.new_for_path(App.basepath).query_filesystem_info("filesystem::size,filesystem::free,filesystem::type", null);
			return App.basepath + "\n" + _("Free") + ": " + GLib.format_size(info.get_attribute_uint64("filesystem::free")) +
				" / " + GLib.format_size(info.get_attribute_uint64("filesystem::size")) + " — " +
				(info.get_attribute_string("filesystem::type") ?? _("unknown filesystem"));
		} catch (Error e){ return App.basepath + "\n" + _("Storage information unavailable"); }
	}

	// Read existing repository metadata only. This describes the repository
	// backup, not every category in a reused backup directory.
	public string backup_source_summary(){
		string unknown = _("Backup source OS: unknown (no verified source metadata)");
		if (App.basepath.strip().length == 0){ return unknown; }
		string path = path_combine(App.redist ? path_combine(App.basepath, "installer") : App.basepath, "repos/files/scoped-repositories.json");
		try{
			var file = File.new_for_path(path);
			var info = file.query_info("standard::type,standard::size", FileQueryInfoFlags.NOFOLLOW_SYMLINKS);
			if (info.get_file_type() != FileType.REGULAR || info.get_size() > 2097152){ return unknown; }
			string contents;
			FileUtils.get_contents(path, out contents);
			if (contents.length > 2097152){ return unknown; }
			var parser = new Json.Parser();
			parser.load_from_data(contents);
			var root = parser.get_root();
			if (root == null || root.get_node_type() != Json.NodeType.OBJECT){ return unknown; }
			var release = root.get_object().get_member("release");
			if (release == null || release.get_node_type() != Json.NodeType.OBJECT){ return unknown; }
			var obj = release.get_object();
			string id = source_field(obj, "ID");
			string codename = source_field(obj, "VERSION_CODENAME");
			if (id.length == 0){ return unknown; }
			return _("Repository backup records source OS") + ": " + id + (codename.length > 0 ? " (" + codename + ")" : "") + "\n" + _("Unverified metadata; other categories may originate elsewhere.");
		} catch (Error e){ return unknown; }
	}

	private string source_field(Json.Object obj, string name){
		var node = obj.get_member(name);
		if (node == null || node.get_node_type() != Json.NodeType.VALUE || node.get_value_type() != typeof(string)){ return ""; }
		string? value = node.get_string();
		if (value == null || value.length > 100){ return ""; }
		// Release IDs/codenames are simple identifiers, not arbitrary display text.
		return Regex.match_simple("^[A-Za-z0-9_.-]+$", value) ? value : "";
	}

	public void queue_workspace_refresh(){
		if (workspace_refresh_timer != 0){ Source.remove(workspace_refresh_timer); }
		workspace_refresh_timer = Timeout.add(300, ()=>{
			workspace_refresh_timer = 0;
			refresh_workspace();
			return false;
		});
	}

	public void refresh_workspace(){
		if (storage_label == null || history_view == null || generations_view == null){ return; }
		storage_label.set_text(storage_summary());
		source_label.set_text(backup_source_summary());
		string first = history_text.strip().length > 0 ? history_text.split("\n", 2)[0].strip() : "";
		recent_operation.set_text(first.length > 0 ? _("Last recorded operation") + ": " + first : _("No recent GUI operation recorded."));
		storage_usage.hide();
		if (App.basepath.length > 0 && dir_exists(App.basepath)){
			try{
				var info = File.new_for_path(App.basepath).query_filesystem_info("filesystem::size,filesystem::free", null);
				uint64 total = info.get_attribute_uint64("filesystem::size");
				uint64 free = info.get_attribute_uint64("filesystem::free");
				if (total > 0 && free <= total){
					double fraction = (double) (total - free) / (double) total;
					storage_usage.set_fraction(fraction);
					storage_usage.text = _("%d%% used").printf((int) (100.0 * fraction));
					storage_usage.show();
				}
			} catch (Error e){ storage_usage.hide(); }
		}
		history_view.buffer.set_text(history_text.strip().length > 0 ? history_text : _("No recorded GUI operations."));
		var result = new StringBuilder();
		if (App.basepath.length > 0 && dir_exists(path_combine(App.basepath, "home"))){
			try{
				var home = File.new_for_path(path_combine(App.basepath, "home"));
				var children = home.enumerate_children("standard::name,standard::type", FileQueryInfoFlags.NOFOLLOW_SYMLINKS);
				FileInfo? child;
				int count = 0;
				while ((child = children.next_file()) != null && count < 100){
					if (child.get_file_type() != FileType.DIRECTORY){ continue; }
					string name = child.get_name();
					if (name == "files" || name.has_prefix(".home-generation-")){
						result.append((name == "files" ? _("Active") : _("Retained or incomplete")) + ": " + name + "\n");
						count++;
					}
				}
				children.close();
			} catch (Error e){ result.append(_("Could not enumerate generations.")); }
		}
		generations_view.buffer.set_text(result.len > 0 ? result.str : _("No visible home generations at this location."));
	}

	private void start_operation_display(){
		operation_active = true;
		operation_title = (App.mode == Mode.RESTORE ? _("Restore") : _("Backup")) + " — " + page_title(current_child);
		string detail = current_child == "all" ? "\n" + box_all.selected_category_summary(App.mode == Mode.RESTORE) : "";
		operation_label.set_text(operation_title + detail + "\n" + _("Running; waiting for command completion"));
		status_label.set_text(_("Operation running"));
		progress_bar.set_fraction(0);
		Timeout.add(150, ()=>{
			if (!operation_active){ return false; }
			progress_bar.pulse();
			return true;
		});
	}

	private void finish_operation_display(int status){
		operation_active = false;
		string outcome = status == 0 ? _("Command completed successfully") : (status < 0 ? _("Completion status unknown") : _("Command returned failure") + " (" + status.to_string() + ")");
		progress_bar.set_fraction(status == 0 ? 1 : 0);
		operation_label.set_text(operation_title + "\n" + outcome + "\n" + _("See detailed logs for individual category outcomes."));
		status_label.set_text(outcome);
		string row = new DateTime.now_local().format("%Y-%m-%d %H:%M") + " — " + operation_title + " — " + outcome;
		var entries = history_text.split("\n");
		var updated = new StringBuilder(row + "\n");
		for (int n = 0; n < entries.length && n < 49; n++){ if (entries[n].length > 0){ updated.append(entries[n] + "\n"); } }
		history_text = updated.str;
		App.save_param(ConfigParam.UI_HISTORY, history_text);
		refresh_workspace();
	}

	private void init_logs_page(){
		logs_page = new Gtk.Box(Orientation.VERTICAL, 6);
		logs_page.margin = 12;

		var description = new Gtk.Label(_("Current session output, including backup and restore commands. Logs may contain private information; review before sharing."));
		description.wrap = true;
		description.xalign = 0;
		logs_page.pack_start(description, false, false, 0);

		var buttons = new Gtk.Box(Orientation.HORIZONTAL, 6);
		var refresh_button = new Gtk.Button.with_label(_("Refresh"));
		refresh_button.clicked.connect(refresh_logs);
		buttons.pack_start(refresh_button, false, false, 0);

		var copy_button = new Gtk.Button.with_label(_("Copy Logs"));
		copy_button.clicked.connect(() => {
			Gtk.TextIter start, end;
			logs_view.buffer.get_bounds(out start, out end);
			Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD).set_text(
				logs_view.buffer.get_text(start, end, false), -1);
		});
		buttons.pack_start(copy_button, false, false, 0);

		var save_button = new Gtk.Button.with_label(_("Save Logs"));
		save_button.clicked.connect(save_displayed_logs);
		buttons.pack_start(save_button, false, false, 0);
		logs_page.pack_start(buttons, false, false, 0);
		var filters = new Gtk.Box(Orientation.HORIZONTAL, 6);
		log_filter = new Gtk.ComboBoxText();
		log_filter.append("all", _("All output"));
		log_filter.append("info", _("Contains info"));
		log_filter.append("warning", _("Contains warning"));
		log_filter.append("error", _("Contains error"));
		log_filter.active_id = "all";
		log_search = new Gtk.SearchEntry();
		log_search.placeholder_text = _("Search logs");
		log_search.get_accessible().set_name(_("Search session logs"));
		filters.pack_start(log_filter, false, false, 0);
		filters.pack_start(log_search, true, true, 0);
		logs_page.pack_start(filters, false, false, 0);
		log_filter.changed.connect(refresh_logs);
		log_search.search_changed.connect(refresh_logs);

		logs_view = new Gtk.TextView();
		logs_view.editable = false;
		logs_view.monospace = true;
		logs_view.wrap_mode = Gtk.WrapMode.WORD_CHAR;
		var scrolled = new Gtk.ScrolledWindow(null, null);
		scrolled.add(logs_view);
		logs_page.pack_start(scrolled, true, true, 0);

		stack.notify["visible-child-name"].connect(() => {
			if (stack.visible_child_name == "logs"){
				refresh_logs();
			}
		});
		logs_page.show_all();
	}

	private void save_displayed_logs(){
		var dialog = new Gtk.FileChooserNative(_("Save Logs"), this,
			Gtk.FileChooserAction.SAVE, _("Save"), _("Cancel"));
		dialog.set_current_name("aptcarry-session.log");
		dialog.set_do_overwrite_confirmation(true);
		if (dialog.run() == Gtk.ResponseType.ACCEPT){
			var destination = dialog.get_file();
			if (destination != null){
				Gtk.TextIter start, end;
				logs_view.buffer.get_bounds(out start, out end);
				string output = logs_view.buffer.get_text(start, end, false);
				try {
					string etag;
					destination.replace_contents(output.data, null, false,
						FileCreateFlags.PRIVATE | FileCreateFlags.REPLACE_DESTINATION, out etag);
				}
				catch (Error e){
					gtk_messagebox(_("Could not save logs"), e.message, this, true);
				}
			}
		}
		dialog.destroy();
	}

	private void refresh_logs(){
		try {
			string output = term.read_session_log();
			var filtered = new StringBuilder();
			string severity = log_filter.active_id ?? "all";
			foreach (string line in output.split("\n")){
				string lower = line.casefold();
				if (severity != "all" && !lower.contains(severity)){ continue; }
				if (log_search.text.length > 0 && !lower.contains(log_search.text.casefold())){ continue; }
				filtered.append(line + "\n");
			}
			string result = filtered.str;
			logs_view.buffer.set_text(result.strip().length > 0 ? result : _("No matching terminal output."));
		}
		catch (Error e){
			logs_view.buffer.set_text(_("Could not read session logs") + ": " + e.message);
		}
	}

	private bool load_selected_page(){

		log_debug("MainWindow: sidebar_button_release(): %s".printf(stack.visible_child_name));

		if (stack.visible_child_name == "overview" || stack.visible_child_name == "history" || stack.visible_child_name == "progress" || stack.visible_child_name == "general" || stack.visible_child_name == "logs" || stack.visible_child_name == "console"){ refresh_workspace(); return false; }

		if (App.basepath.length == 0){
			
			string txt = _("Backup Path Not Selected");
			string msg = _("Select backup path");
			gtk_messagebox(txt, msg, this, true);
			stack.visible_child_name = "general";
			return false;
		}

		switch(stack.visible_child_name){
		case "all":
			box_all.init_ui_mode();
			break;
		case "repos":
			if (mgr_repo.items.size == 0){
				mgr_repo.init_ui_mode(App.mode);
			}
			break;
		case "cache":
			if (mgr_cache.items.size == 0){
				mgr_cache.init_ui_mode(App.mode);
			}
			break;
		case "packages":
			if (mgr_pkg.items.size == 0){
				mgr_pkg.init_ui_mode(App.mode);
			}
			break;
		case "themes":
			if (mgr_themes.items.size == 0){
				mgr_themes.init_ui_mode(App.mode);
			}
			break;
		case "icons":
			if (mgr_icons.items.size == 0){
				mgr_icons.init_ui_mode(App.mode);
			}
			break;
		case "fonts":
			if (mgr_fonts.items.size == 0){
				mgr_fonts.init_ui_mode(App.mode);
			}
			break;
		case "users":
			if (mgr_users.items.size == 0){
				mgr_users.init_ui_mode(App.mode);
			}
			break;
		case "groups":
			if (mgr_groups.items.size == 0){
				mgr_groups.init_ui_mode(App.mode);
			}
			break;
		case "dconf":
			if (mgr_dconf.items.size == 0){
				mgr_dconf.init_ui_mode(App.mode);
			}
			break;
		case "cron":
			if (mgr_cron.items.size == 0){
				mgr_cron.init_ui_mode(App.mode);
			}
			break;
		case "home":
			if (mgr_home.items.size == 0){
				mgr_home.init_ui_mode(App.mode);
			}
			break;
		case "mounts":
			if (mgr_mounts.items.size == 0){
				mgr_mounts.init_ui_mode(App.mode);
			}
			break;
		case "files":
			mgr_files.init_ui_mode(App.mode);
			break;
		case "scripts":
			mgr_scripts.init_ui_mode(App.mode);
			break;
		}

		return false;
	}
	
	private void on_mode_changed(){

		log_debug("MainWindow: on_mode_changed()");

		mgr_repo.items.clear();
		mgr_cache.items.clear();
		mgr_pkg.items.clear();
		mgr_icons.items.clear();
		mgr_themes.items.clear();
		mgr_fonts.items.clear();
		mgr_users.items.clear();
		mgr_groups.items.clear();
		mgr_dconf.items.clear();
		mgr_cron.items.clear();
		mgr_home.items.clear();
		mgr_mounts.items.clear();
		//mgr_files.items.clear(); // doesn't change with mode
		//mgr_scripts.items.clear(); // doesn't change with mode

		mgr_cache.sensitive = !App.redist && App.category_available("cache");
		mgr_users.sensitive = !App.redist;
		mgr_groups.sensitive = !App.redist;
	}

	private void on_guimode_changed(){

		log_debug("MainWindow: on_guimode_changed()");

		switch(App.guimode){
			
		case GUIMode.EASY:
		
			foreach(string page_name in pages.split(" ")){

				if (page_name.strip().length > 0){ remove_page(page_name); }
			}

			foreach(string page_name in "overview all history progress general console logs".split(" ")){

				if (page_name.strip().length == 0){ continue; }
				
				add_page(page_name);
			}
			
			break;
			
		case GUIMode.ADVANCED:
		
			foreach(string page_name in pages.split(" ")){

				if (page_name.strip().length > 0){ remove_page(page_name); }
			}

			string active_pages = "overview all history progress general installer repos cache packages users groups home mounts dconf cron icons themes fonts console logs";

			if (!App.redist){
				active_pages = active_pages.replace("installer","");
			}
			else{
				active_pages = active_pages.replace("cache","").replace("users","").replace("groups","");
			}
			
			foreach(string page_name in active_pages.split(" ")){

				if (page_name.strip().length == 0){ continue; }
				
				add_page(page_name);
			}

			break;
			
		case GUIMode.EXPERT:

			foreach(string page_name in pages.split(" ")){

				if (page_name.strip().length > 0){ remove_page(page_name); }
			}

			string active_pages = "overview all history progress general installer repos cache packages users groups home mounts dconf cron icons themes fonts files scripts console logs";

			if (!App.redist){
				active_pages = active_pages.replace("installer","");
			}
			else{
				active_pages = active_pages.replace("cache","").replace("users","").replace("groups","");
			}
			
			foreach(string page_name in active_pages.split(" ")){

				if (page_name.strip().length == 0){ continue; }
				
				add_page(page_name);
			}
			
			break;
		}
		rebuild_navigation();
	}

	// Check actual navigation without starting privileged operations.
	private bool smoke_test_navigation(){
		var previous = App.guimode;
		bool ok = true;
		foreach (GUIMode mode in new GUIMode[] {GUIMode.EASY, GUIMode.ADVANCED, GUIMode.EXPERT}){
			App.guimode = mode;
			guimode_changed();
			foreach (string page in new string[] {"overview", "history", "progress", "general", "console", "logs"}){
				bool present = false;
				foreach (var child in navigation.get_children()){
					if (child.name == page){ present = true; break; }
				}
				if (!present || stack.get_child_by_name(page) == null){
					stderr.printf("Missing workspace page: %s\n", page);
					ok = false;
					continue;
				}
				show_page(page);
				if (stack.visible_child_name != page){
					stderr.printf("Cannot navigate to: %s\n", page);
					ok = false;
				}
			}
			foreach (string action in new string[] {"backup", "restore"}){
				bool present = false;
				foreach (var child in navigation.get_children()){
					if (child.name == action){ present = true; break; }
				}
				if (!present || stack.get_child_by_name("all") == null){ ok = false; }
			}
			nav_search.text = "logs";
			navigation.invalidate_filter();
			foreach (var child in navigation.get_children()){
				if (child.name == "logs" && !child.get_child_visible()){ ok = false; }
				if (child.name == "overview" && child.get_child_visible()){ ok = false; }
			}
			nav_search.text = "";
			navigation.invalidate_filter();
		}
		App.guimode = previous;
		guimode_changed();
		show_page("overview");
		stdout.printf("GUI navigation smoke: %s\n", ok ? "OK" : "FAILED");
		return ok;
	}

	// Exercise sidebar construction without starting privileged operations.
	public bool smoke_test_capabilities(){
		var previous = App.guimode;
		var previous_redist = App.redist;
		App.redist = true;
		App.guimode = GUIMode.EXPERT;
		guimode_changed();
		bool ok = true;
		foreach (string page in new string[] {"overview", "history", "progress", "general", "all", "installer", "repos", "cache", "packages", "users", "groups", "home", "mounts", "dconf", "cron", "icons", "themes", "fonts", "files", "scripts", "console", "logs"}){
			bool expected = App.category_available(page);
			if (App.redist && (page == "cache" || page == "users" || page == "groups")){ expected = false; }
			if ((stack.get_child_by_name(page) != null) != expected){
				stderr.printf("GUI capability mismatch: %s\n", page);
				ok = false;
			}
		}
		App.redist = previous_redist;
		guimode_changed();
		if (!box_all.smoke_test_profiles()){ ok = false; }
		if (!smoke_test_navigation()){ ok = false; }
		App.guimode = previous;
		guimode_changed();
		stdout.printf("GUI capability smoke: %s\n", ok ? "OK" : "FAILED");
		return ok;
	}

	public bool smoke_start_command(bool failure){
		if (!term.shell_running){
			if (!term.shell_starting){ term.start_shell(); }
			// Smoke tests must only report acceptance after the PTY is ready.
			if (!term.shell_running){ return false; }
		}
		term.feed_command(failure ? "false" : "true", true, true);
		return true;
	}

	private void add_page(string page_name){
		if (!App.category_available(page_name)){ return; }
		
		switch(page_name){
		case "overview": stack.add_titled(overview_page, "overview", _("Overview")); break;
		case "history": stack.add_titled(history_page, "history", _("History")); break;
		case "progress": stack.add_titled(progress_page, "progress", _("Progress")); break;
		case "general":
			stack.add_titled(box_general, "general", _("Preferences"));
			break;
		case "installer":
			stack.add_titled(box_inst, "installer", _("Installer"));
			break;
		case "all":
			if (App.guimode == GUIMode.EASY){
				if (App.mode == Mode.BACKUP){
					stack.add_titled(box_all, "all", _("Backup"));
				}
				else{
					stack.add_titled(box_all, "all", _("Restore"));
				}
			}
			else{
				stack.add_titled(box_all, "all", _("All Items"));
			}
			break;
		case "repos":
			stack.add_titled(mgr_repo, "repos", _("Repos"));
			break;
		case "cache":
			stack.add_titled(mgr_cache, "cache", _("Cache"));
			break;
		case "packages":
			stack.add_titled(mgr_pkg, "packages", _("Packages"));
			break;
		case "users":
			stack.add_titled(mgr_users, "users", _("Users"));
			break;
		case "groups":
			stack.add_titled(mgr_groups, "groups", _("Groups"));
			break;
		case "home":
			stack.add_titled(mgr_home, "home", _("Home"));
			break;
		case "mounts":
			stack.add_titled(mgr_mounts, "mounts", _("Mounts"));
			break;
		case "dconf":
			stack.add_titled(mgr_dconf, "dconf", _("DConf"));
			break;
		case "cron":
			stack.add_titled(mgr_cron, "cron", _("Cron"));
			break;
		case "icons":
			stack.add_titled(mgr_icons, "icons", _("Icons"));
			break;
		case "themes":
			stack.add_titled(mgr_themes, "themes", _("Themes"));
			break;
		case "fonts":
			stack.add_titled(mgr_fonts, "fonts", _("Fonts"));
			break;
		case "files":
			stack.add_titled(mgr_files, "files", _("Files"));
			break;
		case "scripts":
			stack.add_titled(mgr_scripts, "scripts", _("Scripts"));
			break;
		case "console":
			stack.add_titled(term, "console", _("Terminal"));
			break;
		case "logs":
			stack.add_titled(logs_page, "logs", _("Logs"));
			break;
		}
	}

	private void remove_page(string page_name){

		var child = stack.get_child_by_name(page_name);
		
		if (child != null){ stack.remove(child);}
	}

	public void clear_page(string page_name){
		
		switch(page_name){
		case "repos":
			mgr_repo.items.clear();
			break;
		case "cache":
			mgr_cache.items.clear();
			break;
		case "packages":
			mgr_pkg.items.clear();
			break;
		case "users":
			mgr_users.items.clear();
			break;
		case "groups":
			mgr_groups.items.clear();
			break;
		case "home":
			mgr_home.items.clear();
			break;
		case "mounts":
			mgr_mounts.items.clear();
			break;
		case "dconf":
			mgr_dconf.items.clear();
			break;
		case "cron":
			mgr_cron.items.clear();
			break;
		case "icons":
			mgr_icons.items.clear();
			break;
		case "themes":
			mgr_themes.items.clear();
			break;
		case "fonts":
			mgr_fonts.items.clear();
			break;
		case "files":
			mgr_files.items.clear();
			break;
		case "scripts":
			mgr_scripts.items.clear();
			break;
		}
	}

	public bool check_backup_folder() {
		
		if (!dir_exists(App.basepath)) {
			string title = _("Path Not Found");
			string msg = "%s:\n\n%s\n\n%s".printf(_("Path Not Found"), App.basepath, _("Select a valid path for backup location"));
			gtk_messagebox(title, msg, this, false);
			switch_to_general_page();
			return false;
		}

		return true;
	}

	public void switch_to_general_page() {
		stack.visible_child_name = "general";
	}
	
	// actions ------------------------------
	
	public void execute(string cmd, bool _switch_to_terminal, bool _show_action_result_on_exit, bool _refresh_on_exit){

		if (!term.shell_running && !term.shell_starting){ term.start_shell(); }
		if (!term.shell_running && !term.shell_starting){
			gtk_messagebox(_("Terminal unavailable"), _("Could not start a user terminal. Check the session log."), this, false);
			return;
		}
		if (term.shell_running){ term.init_bash(); }
		if (operation_active || term.has_running_process){
			gtk_messagebox(_("Terminal Busy"), _("An operation is already running."), this, true);
			return;
		}

		current_child = stack.visible_child_name;

		switch_to_terminal = _switch_to_terminal;

		show_action_result_on_exit = _show_action_result_on_exit;

		refresh_on_exit = _refresh_on_exit;

		if (switch_to_terminal){
			
			stack.visible_child_name = "console";
		}
		
		sidebar.sensitive = false;

		start_operation_display();
		if (current_child == "all"){ stack.visible_child_name = "progress"; }
		term.child_exited.connect(on_term_child_exit);
		term.feed_command(cmd, true, true);
	}

	public void on_term_child_exit(){

		if (!operation_active){ return; }
		int operation_status = get_status();
		finish_operation_display(operation_status);
		sidebar.sensitive = true;
		
		if (App.mode == Mode.RESTORE){
				
			clear_page(current_child);

			if (current_child == "packages"){

				clear_page("fonts");
				clear_page("icons");
				clear_page("themes");
			}
		}

		if (!switch_to_terminal){

			var box = (ManagerBox) stack.get_child_by_name(current_child);

			bool refresh = false;
			if ((App.mode == Mode.RESTORE) || (current_child == "files") || (current_child == "scripts")){
				refresh = true;
			}

			bool success = (operation_status == 0);
			if (box != null){ box.finish_action(show_action_result_on_exit, success, refresh_on_exit); }

			if (!success){
				stack.visible_child_name = "console";
			}
		}

		term.child_exited.disconnect(on_term_child_exit);
	}

	public int get_status(){
		
		return term.get_status();
	}
	
	
	public void btn_show_about_window(){
		
		var dialog = new AboutWindow(this);

		dialog.authors = {
			"Tony George:teejeetech@gmail.com"
		};

		dialog.contributors = {
			//"Shem Pasamba (Proxy support for package downloads):shemgp@gmail.com"
		};

		dialog.third_party = {
			"Numix project (various icons):https://numixproject.org/",
			"Elementary project (various icons):https://github.com/elementary/icons",
			"Tango project (various icons):http://tango.freedesktop.org/Tango_Desktop_Project",
			"Arc Icon Theme (various icons):https://github.com/horst3180/arc-icon-theme"
		};
		
		dialog.translators = {
			//"B. W. Knight (Korean):https://launchpad.net/~kbd0651",
			//"giulux (Italian):https://launchpad.net/~giulbuntu",
			//"Jorge Jamhour (Brazilian Portuguese):https://launchpad.net/~jorge-jamhour",
			//"Radek Otáhal (Czech):radek.otahal@email.cz",
			//"Rodion R. (Russian):https://launchpad.net/~r0di0n",
			//"Åke Engelbrektson:https://launchpad.net/~eson"
		};

		dialog.documenters = null;
		dialog.artists = null;


		dialog.program_name = AppName;
		dialog.comments = _("Settings & Data Migration Utility for Linux");
		dialog.copyright = "Copyright © 2012-2018";
		dialog.author_name = AppAuthor;
		dialog.author_email = AppAuthorEmail;
		dialog.version = AppVersion;
		dialog.logo = get_app_icon(128); 

		dialog.license = _("AptCarry is distributed under the GNU General Public License, version 3 or later. Inherited source notices and component-specific terms remain unchanged. This program comes with absolutely no warranty.");
		dialog.website = "https://github.com/teejee2008/aptik";
		dialog.website_label = "Original Aptik project";

		dialog.initialize();
		dialog.show_all();
	}

	public void set_sidebar_sensitive(bool _sensitive){
		sidebar.sensitive = _sensitive;
	}

	public void show_paid_version_message(){
		
		if (!App.message_shown){
			
			App.message_shown = true;
			App.save_settings();

			var win = new VersionMessageWindow(this);
		}
	}
}

public enum Mode{
	BACKUP,
	RESTORE,
	MANAGE
}

public enum GUIMode{
	EASY,
	ADVANCED,
	EXPERT
}

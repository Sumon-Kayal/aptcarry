
/*
 * TeeJee.Logging.vala
 *
 * Copyright 2016 Tony George <teejeetech@gmail.com>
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
 
namespace TeeJee.Logging{

	/* Functions for logging messages to console and log files */

	using TeeJee.Misc;

	public DataOutputStream dos_log;
	public string err_log;
	public bool LOG_ENABLE = true;
	public bool LOG_TIMESTAMP = false;
	public bool LOG_COLORS = true;
	public bool LOG_DEBUG = false;
	public bool LOG_COMMANDS = false;
	private size_t operation_log_bytes = 0;
	private const size_t OPERATION_LOG_LIMIT = 2 * 1024 * 1024;
	private Mutex operation_log_lock;
	private const size_t OPERATION_LOG_FINAL_RESERVE = 256;
	private bool operation_log_truncated = false;
	private const string OPERATION_LOG_TRUNCATION = "[WARNING] Operation log size limit reached\n";

	// Adapted from the inherited Aptik file logger; see UPSTREAM-REFERENCES.md.
	// Root-only location, exclusive creation and bounded per-operation output.
	public void start_operation_log(string command){
		if (Posix.geteuid() != 0){ return; }
		try {
			var directory = File.new_for_path("/var/log/aptcarry");
			try {
				directory.make_directory();
			}
			catch (IOError.EXISTS e) {}
			var info = directory.query_info("standard::type,unix::uid,unix::mode",
				FileQueryInfoFlags.NOFOLLOW_SYMLINKS);
			if (info.get_file_type() != FileType.DIRECTORY ||
				info.get_attribute_uint32("unix::uid") != 0 ||
				(info.get_attribute_uint32("unix::mode") & 0077) != 0){
				throw new IOError.PERMISSION_DENIED("Unsafe operation log directory");
			}
			string name = "%s-%s.log".printf(
				new DateTime.now_utc().format("%Y%m%dT%H%M%SZ"), Uuid.string_random());
			dos_log = new DataOutputStream(directory.get_child(name).create(FileCreateFlags.PRIVATE));
			operation_log_bytes = 0;
			operation_log_truncated = false;
			write_operation_log("INFO", "Operation started: " + command);
		}
		catch (Error e){
			stderr.printf("AptCarry: could not initialize private operation log: %s\n", e.message);
		}
	}

	private string operation_log_record(string severity, string message){
		return "[%s] %s %s\n".printf(
			new DateTime.now_utc().format("%Y-%m-%dT%H:%M:%SZ"),
			severity, message.escape());
	}

	private void write_operation_log(string severity, string message){
		operation_log_lock.lock();
		try {
			if (dos_log != null && !operation_log_truncated){
				string record = operation_log_record(severity, message);
				size_t budget = OPERATION_LOG_LIMIT - OPERATION_LOG_FINAL_RESERVE
					- OPERATION_LOG_TRUNCATION.length;
				if (operation_log_bytes > budget || record.length > budget - operation_log_bytes){
					dos_log.put_string(OPERATION_LOG_TRUNCATION);
					operation_log_bytes += OPERATION_LOG_TRUNCATION.length;
					operation_log_truncated = true;
				}
				else {
					dos_log.put_string(record);
					operation_log_bytes += record.length;
				}
				dos_log.flush();
			}
		}
		catch (Error e){
			stderr.printf("AptCarry: log write failed: %s\n", e.message);
			dos_log = null;
		}
		finally { operation_log_lock.unlock(); }
	}

	public void finish_operation_log(bool success){
		operation_log_lock.lock();
		try {
			if (dos_log != null){
				string record = operation_log_record(success ? "INFO" : "ERROR",
					success ? "Operation returned success" : "Operation returned failure");
				if (record.length <= OPERATION_LOG_LIMIT - operation_log_bytes){
					dos_log.put_string(record);
					operation_log_bytes += record.length;
				}
				dos_log.close();
			}
		}
		catch (Error e){ stderr.printf("AptCarry: log close failed: %s\n", e.message); }
		finally {
			dos_log = null;
			operation_log_lock.unlock();
		}
	}

	public void log_msg (string message, bool highlight = false){

		if (!LOG_ENABLE) { return; }

		string msg = "";

		if (highlight && LOG_COLORS){
			msg += "\033[1;38;5;34m";
		}

		if (LOG_TIMESTAMP){
			msg += "[" + timestamp(true) +  "] ";
		}

		msg += message;

		if (highlight && LOG_COLORS){
			msg += "\033[0m";
		}

		msg += "\n";

		stdout.printf ("%s", msg);
		stdout.flush();

		write_operation_log("INFO", message);
	}

	public void log_error (string message, bool highlight = false,
		bool is_warning = false){
			
		if (!LOG_ENABLE) { return; }

		string msg = "";

		if (highlight && LOG_COLORS){
			msg += "\033[1;38;5;160m";
		}

		if (LOG_TIMESTAMP){
			msg += "[" + timestamp(true) +  "] ";
		}

		string prefix = (is_warning) ? _("W") : _("E");

		msg += prefix + ": " + message;

		if (highlight && LOG_COLORS){
			msg += "\033[0m";
		}

		msg += "\n";

		stderr.printf ("%s", msg);
		stderr.flush();
		
		try {
			write_operation_log(is_warning ? "WARNING" : "ERROR", message);

			if (err_log != null){
				err_log += "%s\n".printf(message);
			}
		}
		catch (Error e) {
			stderr.printf ("%s\n", e.message);
		}
	}

	public void log_debug (string message){
		if (!LOG_ENABLE) { return; }

		if (LOG_DEBUG){
			log_msg ("D: " + message);
		}

		// Debug command output is not persisted by default (may contain secrets).
	}

	public void enable_logging(string log_path){
		
		var now = new DateTime.now_local();

		string log_file = "%s/%s.log".printf(log_path, now.format("%Y-%m-%d_%H-%M-%S"));

		try{
			var file = File.new_for_path (log_path);
			if (!file.query_exists ()) {
				file.make_directory_with_parents();
			}

			file = File.new_for_path (log_file);
			if (file.query_exists ()) {
				file.delete ();
			}

			dos_log = new DataOutputStream (file.create(FileCreateFlags.REPLACE_DESTINATION));
			operation_log_bytes = 0;
			operation_log_truncated = false;
			if (LOG_DEBUG){
				log_debug(_("Session log file") + ": %s".printf(log_file));
			}
		}
		catch(Error e){
			stderr.printf ("%s\n", e.message);
		}
	}

	public void log_to_file (string message, bool highlight = false){
		write_operation_log("INFO", message);
	}

	public void log_draw_line(){
		log_msg(string.nfill(70,'='));
	}

	public void err_log_clear(){
		err_log = "";
	}

	public void err_log_disable(){
		err_log = null;
	}
}

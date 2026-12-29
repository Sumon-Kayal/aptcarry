/*
 * BackupManager.vala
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

using GLib;
using Gee;

using TeeJee.Logging;
using TeeJee.FileSystem;
using TeeJee.ProcessHelper;
using TeeJee.System;
using TeeJee.Misc;

public class BackupManager : GLib.Object {
	
	protected LinuxDistro? distro;
	protected User? current_user;
	
	protected bool dry_run = false;
	protected bool redist = false;
	protected string basepath = "";
	protected string item_name = "";

	protected bool apply_selections = false;
	protected Gee.ArrayList<string> exclude_list = new Gee.ArrayList<string>();
	protected Gee.ArrayList<string> include_list = new Gee.ArrayList<string>();
	private bool selections_loaded = false;
	private bool selections_valid = true;
	
	public BackupManager(LinuxDistro? _distro,  User? _current_user, string _basepath, bool _dry_run, bool _redist, bool _apply_selections,  string _item_name){

		distro = _distro;

		current_user = _current_user;

		basepath = _basepath;

		dry_run = _dry_run;

		redist = _redist;

		apply_selections = _apply_selections;

		item_name = _item_name;
	}
	
	public string backup_path {
		owned get {
			return path_combine(basepath, item_name);
		}
	}

	public string files_path {
		owned get{
			return path_combine(backup_path, "files");
		}
	}

	public void init_backup_path(bool keep_files = false){
		
		if (!dir_exists(backup_path)){ dir_create(backup_path); }
		secure_backup_path(backup_path, true);

		if (!keep_files){
			dir_delete(files_path);
		}
		
		if (!dir_exists(files_path)){ dir_create(files_path); }
		secure_backup_path(files_path, true);
	}

	public bool read_selections(){

		if (selections_loaded){ return selections_valid; }
		include_list.clear();
		exclude_list.clear();

		if (!apply_selections){
			selections_loaded = true;
			return true;
		}

		string selections_list = (App.selections_file.length > 0)
			? App.selections_file : path_combine(backup_path, "selections.list");

		if (!file_exists(selections_list)){
			log_error(_("Selection file is missing") + ": %s".printf(selections_list));
			selections_loaded = true;
			selections_valid = false;
			return false;
		}

		string? selections_content = file_read(selections_list);
		if (selections_content == null){
			log_error(_("Failed to read selection file") + ": %s".printf(selections_list));
			selections_loaded = true;
			selections_valid = false;
			return false;
		}

		bool has_entries = false;
		foreach(string raw_name in selections_content.split("\n")){
			string name = raw_name;
			if (name.has_suffix("\r")){ name = name.substring(0, name.length - 1); }
			if (name.strip().length == 0){ continue; }
			if (name.has_prefix("+ ") && name.substring(2).strip().length > 0){
				include_list.add(name.substring(2));
				has_entries = true;
			}
			else if (name.has_prefix("- ") && name.substring(2).strip().length > 0){
				exclude_list.add(name.substring(2));
				has_entries = true;
			}
			else{
				log_error(_("Invalid selection entry") + ": %s".printf(name));
				selections_loaded = true;
				selections_valid = false;
				return false;
			}
		}

		if (!has_entries){
			log_error(_("Selection file contains no entries") + ": %s".printf(selections_list));
			selections_loaded = true;
			selections_valid = false;
			return false;
		}

		selections_loaded = true;
		return true;
	}

	public virtual bool update_permissions_for_backup_files() {

		if (dry_run){ return true; }
		
		bool ok = true;
		bool status = true;

		ok = secure_backup_path(backup_path, true);
		if (!ok){ status = false; }
		
		ok = (Posix.system("/usr/bin/python3 /usr/share/aptcarry/aptcarry-archives.py --protect-tree %s".printf(Shell.quote(backup_path))) == 0);
		if (!ok){ status = false; }

		//ok = chown(backup_path, "root", "root");
		//if (!ok){ status = false; }
		
		return status;
	}

	public virtual bool update_permissions_for_restored_files(string path) {

		if (dry_run){ return true; }
		
		bool ok = true;
		bool status = true;

		ok = chmod(path, "755");
		if (!ok){ status = false; }
		
		ok = chmod_dir_contents(path, "d", "755");
		if (!ok){ status = false; }
		
		ok = chmod_dir_contents(path, "f", "644");
		if (!ok){ status = false; }

		ok = chown(path, "root", "root");
		if (!ok){ status = false; }
		
		return status;
	}
}

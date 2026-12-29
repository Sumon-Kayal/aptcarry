/*
 * UserHomeDataManager.vala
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

using TeeJee.Logging;
using TeeJee.FileSystem;
using TeeJee.ProcessHelper;
using TeeJee.System;

public class UserHomeDataManager : BackupManager {
	
	private bool use_xz = false;

	public UserHomeDataManager(LinuxDistro _distro, User _current_user, string _basepath, bool _dry_run, bool _redist, bool _apply_selections){

		base(_distro, _current_user, _basepath, _dry_run, _redist, _apply_selections, "home");
	}

	public void dump_info(){

		string txt = "";
		
		var mgr = new UserManager(distro, current_user, basepath, dry_run, redist, apply_selections);
		mgr.query_users(false);
		
		foreach(var user in mgr.users_sorted){
			
			if (user.is_system) { continue; }
			
			txt += "NAME='%s'".printf(user.name);
			
			txt += ",DESC='%s'".printf(user.home_path);
			
			txt += ",ENC='%s'".printf(user.has_encrypted_home ? "1" : "0");

			txt += ",ACT='%s'".printf(user.has_encrypted_home ? "0" : "1");
			
			txt += ",SENS='%s'".printf(user.has_encrypted_home ? "0" : "1");
			
			txt += "\n";
		}
		
		log_msg(txt);
	}

	public void dump_info_backup(){

		if (!dir_exists(files_path)) {
			string msg = "%s: %s".printf(Messages.DIR_MISSING, files_path);
			log_error(msg);
			return;
		}

		string txt = "";

		var mgr = new UserManager(distro, current_user, basepath, dry_run, redist, apply_selections);
		mgr.query_users(false);
		
		foreach(var user in mgr.users_sorted){
			
			if (user.is_system) { continue; }

			string bkup_file1 = path_combine(files_path, "%s/data.tar.gz".printf(user.name));
			string bkup_file2 = path_combine(files_path, "%s/data.tar.xz".printf(user.name));

			if (!file_exists(bkup_file1) && !file_exists(bkup_file2)){ continue; }
			
			txt += "NAME='%s'".printf(user.name);
			
			txt += ",DESC='%s'".printf(user.full_name);

			txt += ",ENC='%s'".printf(user.has_encrypted_home ? "1" : "0");

			txt += ",ACT='%s'".printf(user.has_encrypted_home ? "0" : "1"); // check on target system
			
			txt += ",SENS='%s'".printf(user.has_encrypted_home ? "0" : "1"); // check on target system
			
			txt += "\n";
		}
		
		log_msg(txt);
	}

	// backup ----------------------
	
	public bool backup_home(string userlist, bool exclude_hidden, bool _use_xz,
		string exclude_from_file){

		log_msg(string.nfill(70,'-'));
		log_msg("%s: %s".printf(_("Backup"), Messages.TASK_HOME));
		log_msg(string.nfill(70,'-'));

		use_xz = _use_xz;

		var users = get_users(userlist, true);
		if (!read_selections()) { return false; }

		bool status = false;
		string generation = files_path;
		string generation_id = Uuid.string_random();
		if (!dry_run){
			init_backup_path(true);
			// Only entry names become visible; every generation stays private.
			chmod(backup_path, "755");
			if (!redist){
				generation = path_combine(backup_path, ".home-generation-" + generation_id);
				if (Posix.mkdir(generation, 0700) != 0){
					log_error(_("Could not create private home backup staging directory"));
					return false;
				}
				if (!file_write(path_combine(generation, ".generation-id"), generation_id)){
					dir_delete(generation);
					return false;
				}
			}
		}
		status = backup_home_tar(users, exclude_hidden, exclude_from_file, generation);
		if (!dry_run && !redist){
			if (status){
				string helper = "/usr/share/aptcarry/aptcarry-archives.py";
				status = Posix.system("/usr/bin/python3 %s --publish-home-generation %s %s".printf(
					Shell.quote(helper), Shell.quote(generation), Shell.quote(files_path))) == 0;
				if (status){
					log_msg(_("Previous home backup generation retained at") + ": " + generation);
				}
			}
			if (!status){
				// A killed publication helper may have exchanged directories already.
				// Delete only our unpublished staging generation, never the old one.
				string marker = path_combine(generation, ".generation-id");
				if (file_exists(marker) && file_read(marker) == generation_id){
					dir_delete(generation);
				}
				else {
					log_error(_("Home publication outcome uncertain; retaining both generations for inspection"));
				}
			}
		}
		
		if (status){
			log_msg(Messages.BACKUP_OK);
		}
		else{
			log_error(Messages.BACKUP_ERROR);
		}

		return status;
	}

	public bool backup_home_tar(Gee.ArrayList<User> users, bool exclude_hidden, string exclude_from_file, string generation){

		bool status = true;
		int retval = 0;
		int selected_users = 0;
		
		foreach(var user in users){

			if (user.is_system){ continue; }

			if (exclude_list.contains(user.name)){ continue; }
			selected_users++;

			log_msg("%s: %s ~ %s\n".printf(_("User"), user.name, user.full_name));
			
			if (!dir_exists(user.home_path)){
				log_error("%s: %s".printf(Messages.DIR_MISSING, user.home_path));
				status = false;
				log_msg(string.nfill(70,'-'));
				continue;
			}
			
			string backup_path_user = "";

			string src_path_user = "";

			if (redist){
				
				backup_path_user = backup_path;

				src_path_user = user.home_path; // always use home data in redist mode. use decrypted home data for encrypted home.
			}
			else{
				backup_path_user = path_combine(generation, user.name);

				if (!dry_run && Posix.mkdir(backup_path_user, 0700) != 0){
					log_error(_("Could not create staged user backup directory") + ": " + backup_path_user);
					status = false;
					continue;
				}

				if (user.has_encrypted_home){
					src_path_user = user.get_home_ecryptfs_path();
				}
				else{
					src_path_user = user.home_path;
				}
			}

			// save exclude list -----------------------

			string exclude_list = "";
			
			if (redist || !user.has_encrypted_home){

				exclude_list = path_combine(backup_path_user, redist ?
					"exclude." + Uuid.string_random() + ".part" : "exclude.list");
				string exclusions = exclude_list_create(user, exclude_hidden, exclude_from_file, true);
				if (!dry_run && !file_write(exclude_list, exclusions)){
					if (redist){ file_delete(exclude_list); }
					log_error(_("Could not write backup exclusions"));
					status = false;
					continue;
				}
			}

			// prepare -----------------------------------------

			string basename = "data.tar";

			if (!redist && user.has_encrypted_home){
				basename = "data-ecryptfs.tar";
			}
			
			string tar_file = path_combine(backup_path_user, basename + (use_xz ? ".xz" : ".gz"));

			string tar_file_gz = path_combine(backup_path_user, basename +".gz");

			string tar_file_xz = path_combine(backup_path_user, basename +".xz");


			string compressor = use_xz ? "xz" : "gzip";

			// create script -----------------------------------------
			
			string temp_file = tar_file + "." + Uuid.string_random() + ".part";
			
			var cmd = "";

			cmd += "umask 077; set -o noclobber; cd '%s' || exit 1; ".printf(escape_single_quote(src_path_user));

			cmd += "tar cf -";

			if (exclude_list.length > 0){
				cmd += " --exclude-from='%s'".printf(escape_single_quote(exclude_list));
			}
			
			cmd += " -C '%s'".printf(escape_single_quote(src_path_user));

			if (!redist && exclude_hidden){
				// Treat filenames starting with a dash as data, not tar options.
				cmd += " -- ./*";
			}
			else{
				cmd += " .";
			}
			
			//.printf(escape_single_quote(file_basename(user.home_path)));

			//cmd += " 2>/dev/null";

			string cmd_exc = "";
			if (exclude_list.length > 0){
				cmd_exc = " --exclude-from='%s'".printf(escape_single_quote(exclude_list));
			}
	
			cmd += " | pv -s $(du -sb '%s' %s | awk '{print $1}')".printf(escape_single_quote(src_path_user), cmd_exc);

			cmd += " | %s > '%s'".printf(compressor, escape_single_quote(temp_file));

			// Preserve the pipeline status: do not append a command that masks failure.

			// execute ---------------------------------

			log_msg("%s: '%s'\n".printf(_("Archiving"), src_path_user));
			
			if (dry_run){
				log_msg("$ %s".printf(cmd));
				continue;
			}

			log_debug("$ %s".printf(cmd));
			retval = Posix.system("/bin/bash -o pipefail -c %s".printf(Shell.quote(cmd)));

			if (retval == 0){
				retval = Posix.system("%s -t -- %s".printf(compressor, Shell.quote(temp_file)));
			}

			if (retval == 0 && !file_move(temp_file, tar_file, false)){
				retval = 1;
			}

			if (retval != 0){
				status = false;
				file_delete(temp_file);
				if (redist && exclude_list.length > 0){ file_delete(exclude_list); }
				log_error(_("Home backup failed. Close applications that are modifying files and retry. Any previous archive has been retained."));
			}
			else{
				if (tar_file_gz != tar_file && file_exists(tar_file_gz)){ file_delete(tar_file_gz); }
				if (tar_file_xz != tar_file && file_exists(tar_file_xz)){ file_delete(tar_file_xz); }
				if (redist && exclude_list.length > 0 &&
					!file_move(exclude_list, path_combine(backup_path_user, "exclude.list"), false)){
					log_error(_("Archive published, but could not update the redistribution exclusions"), false, true);
					file_delete(exclude_list);
				}
				log_msg("Created: %s".printf(tar_file.replace(basepath, "$basepath")));
			}

			log_msg(string.nfill(70,'-'));
		}

		if (selected_users == 0){
			log_error(_("No users selected for home backup"));
			return false;
		}
		return status;
	}

	public string exclude_list_create(User user, bool exclude_hidden, string exclude_from_file, bool tar_format){
		
		string txt = "";

		var list = new Gee.ArrayList<string>();
		
		list.add(".thumbnails");
		list.add(".cache");
		list.add(".dbus");
		list.add(".gvfs");
		list.add(".config/dconf/user");
		list.add(".local/share/Trash");
		list.add(".local/share/trash");
		list.add(".mozilla/firefox/*.default/Cache");
		list.add(".mozilla/firefox/*.default/Cache2");
		list.add(".mozilla/firefox/*.default/OfflineCache");
		list.add(".mozilla/firefox/*.default/startupCache");
		list.add(".opera/cache");
		list.add(".kde/share/apps/kio_http/cache");
		list.add(".kde/share/cache/http");
		list.add(".gksu.lock");
		list.add(".temp");
		list.add(".xsession-errors*");
		list.add(".Xauthority");
		list.add(".ICEauthority");
		list.add(".sudo_as_admin_successful");

		if (redist){
			list.add(".bazaar/bazaar.conf");
			list.add(".gitconfig");
			list.add(".gnupg");
			list.add(".ssh");
			list.add(".config/google-chrome/Default/Login Data");
		}

		if ((exclude_from_file.length > 0) && file_exists(exclude_from_file)){

			foreach(string line in file_read(exclude_from_file).split("\n")){
				
				if (line.strip().length > 0){
					
					list.add(line); // don't strip
				}
			}
		}

		foreach(var item in list){
			log_msg("%s: %s".printf(_("exclude"), path_combine(user.home_path, item)));
		}

		log_msg("");

		/*int index = user.home_path.length + 1;

		foreach(var item in list){
			if (tar_format){
				txt += "%s\n".printf(item[index:item.length]);
			}
			else{
				txt += "%s\n".printf(item);
			}
		}*/

		//if (dry_run || LOG_DEBUG){
			//log_msg("Exclude:\n%s\n".printf(txt));
		//}

		foreach(var item in list){
			txt += "%s\n".printf(item);
		}

		return txt;
	}

	// restore -----------------------------
	
	public bool restore_home(string userlist){

		log_msg(string.nfill(70,'-'));
		log_msg("%s: %s".printf(_("Restore"), Messages.TASK_HOME));
		log_msg(string.nfill(70,'-'));
		
		if (!dir_exists(backup_path)) {
			string msg = "%s: %s".printf(Messages.DIR_MISSING, backup_path);
			log_error(msg);
			return false;
		}

		bool status = true;

		var users = get_users(userlist, false);

		if (!read_selections()) { return false; }
		
		// restore ----------------------------------------

		bool ok = restore_home_tar(users, userlist);

		if (!ok){ status = false; }
		
		if (status){
			log_msg(Messages.RESTORE_OK);
		}
		else{
			log_error(Messages.RESTORE_ERROR);
		}

		return status;
	}

	public bool restore_home_tar(Gee.ArrayList<User> users, string userlist){

		bool status = true;
		int restored = 0;
		if (userlist.length > 0){
			foreach (string name in userlist.split(",")){
				bool found = false;
				foreach (var user in users){ if (user.name == name && !user.is_system){ found = true; break; } }
				if (!found){ log_error(_("Selected target user not found") + ": " + name); status = false; }
			}
		}

		var grpmgr = new GroupManager(distro, current_user, basepath, dry_run, redist, apply_selections);
		grpmgr.query_groups(false);

		string backup_path_user = "";
		
		foreach(var user in users){

			if (user.is_system){ continue; }

			if (exclude_list.contains(user.name)){ continue; }

			log_msg("%s: %s ~ %s\n".printf(_("User"), user.name, user.full_name));
			

			if (redist){
				backup_path_user = backup_path;
			}
			else{
				backup_path_user = path_combine(files_path, user.name);
			}
			
			if (!dir_exists(backup_path_user)){
				if (userlist.length > 0 || redist){ status = false; }
				log_msg(_("No backup found for this user") + ": " + user.name);
				log_msg(string.nfill(70,'-'));
				continue;
			}

			if (!dir_exists(user.home_path)){
				log_error("%s: %s".printf(Messages.DIR_MISSING, user.home_path));
				status = false;
				continue;
			}

			// prepare ------------------------------------------

			string basename = "data.tar";

			string tar_file = path_combine(backup_path_user, basename);

			bool encrypted_home = false;

			if (file_exists(tar_file + ".xz")){
				tar_file = tar_file + ".xz";
			}
			else if (file_exists(tar_file + ".gz")){
				tar_file = tar_file + ".gz";
			}
			else{

				// check for ecryptfs backup
				
				basename = "data-ecryptfs.tar";

				tar_file = path_combine(backup_path_user, basename);

				if (file_exists(tar_file + ".xz")){
					tar_file = tar_file + ".xz";
					encrypted_home = true;
				}
				else if (file_exists(tar_file + ".gz")){
					tar_file = tar_file + ".gz";
					encrypted_home = true;
				}
				else{
					status = false;
					log_error(_("No backup found"));
					log_msg(string.nfill(70,'-'));
					continue;
				}
			}

			if (encrypted_home && !cmd_exists("ecryptfs-migrate-home")){
				log_error(_("Encrypted home restoration requires eCryptfs utilities installed in advance; no packages will be installed automatically."));
				status = false;
				continue;
			}
			string dst_path_user = "";

			if (!redist && encrypted_home){
				dst_path_user = user.get_home_ecryptfs_path();
			}
			else{
				dst_path_user = user.home_path;
			}
			
			if (!unzip_archive(tar_file, dst_path_user, dry_run)){
				status = false;
				continue;
			}
			restored++;
			if (dry_run){ continue; }
			if (!update_owner_for_directory_contents(user, grpmgr.groups_sorted)){ status = false; }


			log_msg(string.nfill(70,'-'));
		}

		if (redist){

			string tar_file_gz = path_combine(backup_path, "data.tar.gz");

			string tar_file_xz = path_combine(backup_path, "data.tar.xz");

			if (file_exists(tar_file_xz)){
				if (!extract_to_etc_skel(tar_file_xz)){ status = false; }
			}
			else if (file_exists(tar_file_gz)){
				if (!extract_to_etc_skel(tar_file_gz)){ status = false; }
			}
		}
		
		if (!redist && restored == 0){
			log_error(_("No matching home archive was restored."));
			return false;
		}
		return status;
	}

	public bool extract_to_etc_skel(string tar_file){
		return unzip_archive(tar_file, "/etc/skel", dry_run);
	}

	public bool fix_home_ownership(string userlist){

		if (!dry_run){
			log_msg(_("Updating ownership for home directory..."));
		}

		bool status = true;

		// build user list -----------------------
		
		var usmgr = new UserManager(distro, current_user, basepath, dry_run, redist, apply_selections);
		usmgr.query_users(false);

		var users = new Gee.ArrayList<User>();
		
		if (userlist.length == 0){
			users = usmgr.users_sorted;
		}
		else{
			foreach(string username in userlist.split(",")){
				foreach(var user in usmgr.users_sorted){
					if (user.name == username){
						users.add(user);
						break;
					}
				}
			}
		}
		
		// update ----------------------------------------

		bool ok = true;

		var grpmgr = new GroupManager(distro, current_user, basepath, dry_run, redist, apply_selections);
		grpmgr.query_groups(false);
		
		foreach(var user in users){

			if (user.is_system){ continue; }

			log_msg("%s: %s ~ %s\n".printf(_("User"), user.name, user.full_name));
			
			if (!dir_exists(user.home_path)){
				log_error("%s: %s".printf(Messages.DIR_MISSING, user.home_path));
				log_msg(string.nfill(70,'-'));
				continue;
			}

			update_owner_for_directory_contents(user, grpmgr.groups_sorted);

			log_msg(string.nfill(70,'-'));
		}
		
		if (!ok){ status = false; }
		
		if (status){
			log_msg(Messages.RESTORE_OK);
		}
		else{
			log_error(Messages.RESTORE_ERROR);
		}

		log_msg(string.nfill(70,'-'));

		return status;
	}

	public bool update_owner_for_directory_contents(User user, Gee.ArrayList<Group> groups){

		string usergroup = user.get_primary_group_name(groups);

		bool ok = true;
		
		if (!dry_run){
			ok = chown(user.home_path, user.name, usergroup);
		}
		
		log_msg("%s: %s (%s,%s)".printf(_("Updated owner for home directory contents"), user.home_path, user.name, usergroup));

		return ok;
	}

	public Gee.ArrayList<User> get_users(string userlist, bool is_backup){

		var mgr = new UserManager(distro, current_user, basepath, dry_run, redist, apply_selections);
		mgr.query_users(false);

		var users = new Gee.ArrayList<User>();
		
		if (redist && is_backup){
			users.add(current_user);
		}
		else if (userlist.length == 0){
			users = mgr.users_sorted;
		}
		else{
			foreach(string username in userlist.split(",")){
				foreach(var user in mgr.users_sorted){
					if (user.name == username){
						users.add(user);
						break;
					}
				}
			}
		}

		if (redist){
			
			User? root = null;
			
			foreach(var user in users){
				if (user.name == "root"){
					root = user;
					break;
				}
			}
			if (root != null){
				users.remove(root);
			}
		}

		return users;
	}
	
	// TAR helpers ----------------

	public static bool zip_archive(string src_path, string backup_path, string file_name) {
		
		//string file_name = name + ".tar.gz";
		string tar_file = path_combine(backup_path, file_name);

		if (!dir_exists(backup_path)){
			dir_create(backup_path);
		}

		// prepare -----------------------------------------
		
		//if (file_exists(tar_file)){
		//	file_delete(tar_file);
		//}

		var gz_file = tar_file.replace(".tar.xz",".tar.gz");
		var xz_file = tar_file.replace(".tar.gz",".tar.xz");

		string compressor = tar_file.has_suffix(".xz") ? "xz" : "gzip";
		
		string temp_file = tar_file + "." + Uuid.string_random() + ".part";

		// create script --------------------------------------------
		
		string cmd = "";
		
		//cmd = "tar czvf '%s' '%s'".printf(tar_file, src_path);

		cmd += "umask 077; set -o noclobber; tar cf - -- %s".printf(Shell.quote(src_path));
		
		cmd += " | pv -s $(du -sb '%s' | awk '{print $1}')".printf(escape_single_quote(src_path));
		
		cmd += " | %s > '%s'".printf(compressor, escape_single_quote(temp_file));

		log_debug(cmd);

		//log_msg(string.nfill(70,'-'));
		log_msg("%s: %s".printf(_("Archiving"), src_path));
		log_msg("");
		
		int status = Posix.system("/bin/bash -o pipefail -c %s".printf(Shell.quote(cmd)));

		// Never publish a custom archive that the system restore policy rejects.
		string helper = "/usr/share/aptcarry/aptcarry-archives.py";
		if (status == 0){
			status = Posix.system("/usr/bin/python3 %s --check-system-backup %s".printf(Shell.quote(helper), Shell.quote(temp_file)));
		}
		if (status == 0){
			status = Posix.system("/usr/bin/python3 %s --protect %s 600".printf(Shell.quote(helper), Shell.quote(temp_file)));
		}
		if (status == 0 && !file_move(temp_file, tar_file, false)){ status = 1; }

		if (status != 0){
			file_delete(temp_file);
			log_msg("%s: %s".printf(_("Deleted"), temp_file));
		}
		else{
			// Keep any previous backup until the replacement is validated and published.
			if (gz_file != tar_file && file_exists(gz_file)){ file_delete(gz_file); }
			if (xz_file != tar_file && file_exists(xz_file)){ file_delete(xz_file); }
			log_msg("%s: %s".printf(_("Created"), tar_file));
		}

		if (status == 0){
			log_msg(Messages.BACKUP_OK);
		}
		else{
			log_error(Messages.BACKUP_ERROR);
		}
		
		log_msg(string.nfill(70,'-'));

		return (status == 0);
	}
	
	// Validate the archive and extract from the same open file, without following backup symlinks.
	public static bool unzip_archive(string tar_file, string dst_path, bool dry_run) {
		string helper = "/usr/share/aptcarry/aptcarry-archives.py";
		if (!file_exists(helper)){
			log_error(_("Archive validation helper is missing; refusing extraction."));
			return false;
		}
		string cmd = "/usr/bin/python3 %s %s %s%s".printf(
			Shell.quote(helper), Shell.quote(tar_file), Shell.quote(dst_path),
			dry_run ? " --check" : "");
		int status = Posix.system(cmd);
		if (status != 0){ log_error(Messages.RESTORE_ERROR); }
		return status == 0;
	}

	public static bool list_archive(string tar_file) {

		//check file
		if (!file_exists(tar_file)) {
			log_error(_("File not found") + ": '%s'".printf(tar_file));
			return false;
		}

		// silent -- no -v
		string cmd = "tar tf '%s'".printf(tar_file);
		
		log_debug("$ %s".printf(cmd));

		log_msg("%s: %s".printf(_("Listing"), tar_file));
		log_msg("");

		int status = 0;
		
		status = Posix.system(cmd);

		log_msg(string.nfill(70,'-'));
		
		return (status == 0);
	}
}

/*
 * PackageCacheManager.vala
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

public class PackageCacheManager : BackupManager {
	
	public PackageCacheManager(LinuxDistro _distro, User _current_user, string _basepath, bool _dry_run, bool _redist, bool _apply_selections){

		base(_distro, _current_user, _basepath, _dry_run, _redist, _apply_selections, "cache");
	}

	public void dump_info(){

		string txt = "";

		string system_cache = "";

		switch(distro.dist_type){
		case "debian":
			system_cache = "/var/cache/apt/archives";
			break;

		default:
			log_error(Messages.UNKNOWN_DISTRO);
			return;
		}

		if (system_cache.length == 0){ return; }

		var list = dir_list_names(system_cache, false);
		
		foreach(var name in list){
			

			if ((distro.dist_type == "debian") && !name.has_suffix(".deb")){
				continue;
			}
			
			txt += "NAME='%s'".printf(name);

			txt += ",ACT='%s'".printf("1");
			
			txt += ",SENS='%s'".printf("1");
			
			txt += "\n";
		}
		
		log_msg(txt);
	}

	public void dump_info_backup(){

		if (!dir_exists(backup_path)) {
			string msg = "%s: %s".printf(Messages.DIR_MISSING, backup_path);
			log_error(msg);
			return;
		}

		string txt = "";

		string backup_path_dist = path_combine(files_path, distro.dist_type);

		var list = dir_list_names(backup_path_dist, false);

		//log_debug("backup_path_dist: %s".printf(backup_path_dist));
		//log_debug("count: %d".printf(list.size));
		
		foreach(var name in list){
			

			if ((distro.dist_type == "debian") && !name.has_suffix(".deb")){
				continue;
			}
			
			txt += "NAME='%s'".printf(name);

			txt += ",ACT='%s'".printf("1");
			
			txt += ",SENS='%s'".printf("1");
			
			txt += "\n";
		}
		
		log_msg(txt);
	}
	
	// save -------------------------------------------

	public bool backup_cache(bool copyback){

		if (copyback){
			log_msg(string.nfill(70,'-'));
			log_msg(_("Copying new packages to backup path"));
			log_msg("");
		}
		else{
			log_msg(string.nfill(70,'-'));
			log_msg("%s: %s".printf(_("Backup"), Messages.TASK_CACHE));
			log_msg(string.nfill(70,'-'));
		}
		
		if (!copyback && !read_selections()) { return false; }
		init_backup_path(true);
		
		string backup_path_distro = path_combine(files_path, distro.dist_type);
		dir_create(backup_path_distro);
		chmod(backup_path_distro, "a+rwx");

		
		
		string system_cache = "";
		string filter = "";

		switch(distro.dist_type){
		case "debian":
			system_cache = "/var/cache/apt/archives";
			filter = " --include=\"*.deb\" --exclude=\"*\"";
			break;

		default:
			log_error(Messages.UNKNOWN_DISTRO);
			return false;
		}

		string cmd = "rsync -avh";

		if (dry_run){
			cmd += " --dry-run";
		}
		
		cmd += " --exclude=lock --exclude=partial/ --exclude=apt-fast/";
		
		cmd += filter;
		
		cmd += " '%s/'".printf(escape_single_quote(system_cache));
		
		cmd += " '%s/'".printf(escape_single_quote(backup_path_distro));

		int status = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			status = Posix.system(cmd);
		}

		log_msg("");

		if (status != 0){
			log_error(Messages.BACKUP_ERROR);
			return false;
		}
		if (!update_permissions_for_backup_files()){
			log_error(Messages.BACKUP_ERROR);
			return false;
		}
		
		//log_msg(string.nfill(70,'-'));
		log_msg(Messages.BACKUP_OK);

		return true;
	}

	// restore ---------------------------------------
	
	public bool restore_cache(){

		log_msg(string.nfill(70,'-'));
		log_msg("%s: %s".printf(_("Restore"), Messages.TASK_CACHE));
		log_msg(string.nfill(70,'-'));

		string backup_cache = path_combine(files_path, distro.dist_type);

		if (!dir_exists(backup_cache)){
			log_error("%s: %s".printf(Messages.DIR_MISSING, backup_cache));
			return false;
		}

		if (!read_selections()) { return false; }

		string system_cache = "";
		string filter = "";

		switch(distro.dist_type){
		case "debian":
			system_cache = "/var/cache/apt/archives";
			filter = " --include=\"*.deb\" --exclude=\"*\"";
			break;

		default:
			log_error(Messages.UNKNOWN_DISTRO);
			return false;
		}

		string cmd = "rsync -avh --no-perms --no-owner --no-group --omit-dir-times";

		if (dry_run){
			cmd += " --dry-run";
		}
		
		cmd += " --exclude=lock --exclude=partial --exclude=apt-fast";
		cmd += filter;
		cmd += " '%s/'".printf(escape_single_quote(backup_cache));
		cmd += " '%s/'".printf(escape_single_quote(system_cache));

		int status = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			status = Posix.system(cmd);
		}

		log_msg("");
		if (!dry_run && status == 0){
			// Only restored package archives: partial/ and unrelated files are untouched.
			int permission_status = Posix.system("find '%s' -maxdepth 1 -type f -name '*.deb' -exec chown root:root '{}' + -exec chmod 644 '{}' +".printf(escape_single_quote(system_cache)));
			if (permission_status != 0){
				log_error(_("Failed to set restored package cache permissions"));
				status = permission_status;
			}
		}

		if (status != 0){
			log_error(_("Package cache restore failed"));
			return false;
		}

		log_msg("");
		log_msg(Messages.RESTORE_OK);
		return true;
	}

	// clear -----------------------------------------
	
	public bool clear_system_cache(bool no_prompt){

		string cmd = "";
		
		switch(distro.dist_type){
			
		case "debian":
			cmd = distro.package_manager;
			cmd += " clean";
			break;

		default:
			log_error(Messages.UNKNOWN_DISTRO);
			return false;
		}

		int status = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			status = Posix.system(cmd);
		}

		log_msg(string.nfill(70,'-'));

		if (status == 0){
			log_msg(_("Removed packages from system cache"));
			log_msg(string.nfill(70,'-'));
		}

		return (status == 0);
	}

}

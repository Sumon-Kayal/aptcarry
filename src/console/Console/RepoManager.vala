/*
 * RepoManager.vala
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

public class RepoManager : BackupManager {

	public Gee.HashMap<string,Repo> repos = new Gee.HashMap<string,Repo>();

	// Debian/Ubuntu only. When true, legacy Aptik behaviour that trusts the contents of a
	// backup is allowed: custom .list files are restored as-is, apt.keys is imported into
	// the global APT keyring, and missing keys are fetched from a keyserver.
	// Off by default; enabled with --legacy-repos.
	public bool legacy_repos = false;

	public RepoManager(LinuxDistro _distro, User _current_user, string _basepath, bool _dry_run, bool _redist, bool _apply_selections){

		base(_distro, _current_user, _basepath, _dry_run, _redist, _apply_selections, "repos");

		check_repos();
	}

	// check -------------------------------------------

	public void check_repos(){

		log_debug("check_repos()");

		repos = new Gee.HashMap<string,Repo>();
		
		switch(distro.dist_type){
		case "fedora":
			check_repos_fedora();
			break;
		case "arch":
			check_repos_arch();
			break;
		case "debian":
			check_repos_debian();
			break;
		}
	}

	public void check_repos_fedora(){
		
		// NOT IMPLEMENTED

		log_msg(_("Not Implemented"));
	}

	public void check_repos_arch(){
		
		string txt = file_read("/etc/pacman.conf");

		Repo repo = null;
		
		foreach(string line in txt.split("\n")){

			if (line.strip().has_prefix("#")){ continue; }

			var match = regex_match("""\[(.*)\]""", line);
				
			if (match != null){
				
				string name = match.fetch(1).strip();

				if (name == "options"){ continue; }

				repo = new Repo.from_name(name);
				repo.is_selected = true;
				repo.is_installed = true;
				repo.type = "unofficial";
				repos[name] = repo;

				repo.text = "%s\n".printf(line);
				
				continue;
			}

			if (repo != null){
				if (line.strip().length > 0){
					repo.text += "%s\n".printf(line);
				}
				else{
					repo = null; // finish appending lines
				}
			}
		}
	}

	public void check_repos_debian(){
		
		var list = dir_list_names("/etc/apt", true);
		var list2 = dir_list_names("/etc/apt/sources.list.d", true);
		list.add_all(list2);

		foreach(string list_file in list){
			
			if (!list_file.has_suffix(".list")){ continue; } // .list.save will be excluded as well
			if (file_basename(list_file) == "sources.list"){ continue; }

			bool repo_added = false;

			string txt = file_read(list_file);
			
			foreach(string line in txt.split("\n")){

				var match = regex_match("""^deb\s+(?:\[[^\]]*\]\s+)?https?://ppa\.launchpad(?:content)?\.net/([a-z0-9.+-]+/[a-z0-9.+-]+)""", line);
				
				if (match != null){
					
					string name = match.fetch(1).strip();

					var repo = new Repo.from_name(name);
					repo.is_selected = true;
					repo.is_installed = true;
					repo.type = "lp";
					repos[name] = repo;

					repo_added = true;
				}
			}

			if (!repo_added){
				var repo = new Repo.from_list_file_debian(list_file);
				repo.is_selected = true;
				repo.is_installed = true;
				repo.type = "";
				repos[repo.name] = repo;
			}
		}

		// Use the same deb822 parser as the backup helper, including folded fields.
		string inventory, errors;
		if (exec_script_sync("/usr/bin/python3 /usr/share/aptcarry/aptcarry-repositories.py inventory", out inventory, out errors) == 0){
			foreach(string line in inventory.split("\n")){
				bool is_ppa = line.has_prefix("ppa:");
				if (!is_ppa && !line.has_prefix("source:")){ continue; }
				string name = line.substring(is_ppa ? 4 : 7).strip();
				if (name.length == 0 || repos.has_key(name)){ continue; }
				var repo = new Repo.from_name(name);
				repo.is_selected = true;
				repo.is_installed = true;
				repo.type = is_ppa ? "lp" : "scoped";
				if (!is_ppa){ repo.description = "Scoped repository (Signed-By)"; }
				repos[name] = repo;
			}
		}

		check_packages_in_repo_debian();
	}

	private void check_packages_in_repo_debian(){

		try{
			FileInfo info;
			File file = File.new_for_path("/var/lib/apt/lists");
			FileEnumerator enumerator = file.enumerate_children ("%s".printf(FileAttribute.STANDARD_NAME), 0);
			
			while ((info = enumerator.next_file()) != null) {
				
				string file_name = info.get_name();
				if (regex_match("""_Packages(?:\.(?:lz4|gz|xz|zst|bz2))?$""", file_name) == null){ continue; }

				Repo? repo = null;
				
				var match = regex_match("""ppa\.launchpad(?:content)?\.net_([^_]*)_([^_]*)""", file_name);
				
				if (match != null){
					
					string name = "%s/%s".printf(match.fetch(1), match.fetch(2));
					
					if (repos.has_key(name)){
						repo = repos[name];
					}
				}
				
				if (repo == null){

					//log_debug("file_name: " + file_name);

					foreach(var item in repos.values){
						
						var suggested = item.suggested_list_file_name();

						if ((suggested.length > 0) && file_name.contains(suggested)){
							repo = item;
							//log_debug("repo-match: " + repo.name);
							break;
						}
					}
				}

				if (repo == null){
					//log_msg("W: Repo not found for package list: %s".printf(file_name));
					continue;
				}

				string file_path = path_combine("/var/lib/apt/lists", file_name);

				var list = new Gee.ArrayList<string>();
				
				string index_text;
				if (file_name.has_suffix("_Packages")){
					index_text = file_read(file_path);
				}
				else{
					string index_error;
					if (exec_script_sync("/usr/lib/apt/apt-helper cat-file " + Shell.quote(file_path), out index_text, out index_error) != 0){ continue; }
				}
				foreach(string line in index_text.split("\n")){

					var match2 = regex_match("""Package: (.*)""", line);
					
					if (match2 != null){

						string pkgname = match2.fetch(1);
						
						if (!list.contains(pkgname)){
							list.add(pkgname);
						}
						
						continue;
					}

					// NOTE: A single list file can have info for packages of multiple architectures
				}

				if (list.size == 0) { continue; } // continue with next file

				list.sort((a,b) => {
					return (a.length - b.length);
				});

				repo.description = "";
				for(int i=0; (i < 10) && (i < list.size) && (repo.description.length < 50); i++){
					if (repo.description.length > 0){
						repo.description += " ";
					}
					repo.description += list[i];
				}

				if (repo.is_disabled){
					repo.description += "(disabled) ";
				}
			}
		}
		catch(Error e){
			log_error(e.message);
		}
	}
	
	public Gee.ArrayList<Repo> repos_sorted {
		owned get{

			var list = new Gee.ArrayList<Repo>();
		
			foreach(var pkg in repos.values) {
				list.add(pkg);
			}

			list.sort((a, b) => {
				if (a.type == b.type){
					return strcmp(a.name, b.name);
				}
				else{
					return strcmp(a.type, b.type);
				}
			});

			return list;
		}
	}

	// list ---------------------------------------

	public void dump_info(){

		string txt = "";

		read_selections();
		
		foreach(var repo in repos_sorted){
			
			if (!repo.is_installed){ continue; }

			bool selected = !repo.is_disabled;
			if (exclude_list.contains(repo.name)){ selected = false; }
			
			txt += "NAME='%s'".printf(repo.name);

			txt += ",DESC='%s'".printf(repo.description);
			
			txt += ",ACT='%s'".printf(selected ? "1" : "0");
			
			txt += ",SENS='%s'".printf("1");
			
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

		var list = dir_list_names(files_path, true);

		read_selections();
		
		foreach(string file_path in list) {

			// The JSON manifest is not itself a selectable repository.
			if (file_basename(file_path) == "scoped-repositories.json"){ continue; }
			string ftext = file_read(file_path);
			
			if (ftext.strip().length == 0) { continue; }

			string name = file_basename(file_path);
			string desc = "";
			bool disabled = false;

			if (name == "CODENAME"){ continue; }

			if (name == "apt.keys"){ continue; }

			if (name == "exclude.list"){ continue; }

			if (name == "launchpad-ppas.list"){

				foreach(var line in ftext.split("\n")){

					if (line.strip().length == 0){ continue; }

					if (line.strip().has_prefix("#")){ continue; }
					
					if (line.contains("#")){
						name = line.split("#")[0].strip();
						desc = line.split("#")[1].strip();
					}
					else{
						name = line.strip();
					}

					txt += get_dump_line(name, desc, false);
				}
			}
			else {

				name = name.replace(".list","");
				
				foreach(var line in ftext.split("\n")){
					if (line.strip().has_prefix("# aptik-desc:")){
						desc = line.split("# aptik-desc:")[1].strip();
					}
				}

				bool has_lines = false;
				foreach(var line in ftext.split("\n")){
					if ((line.strip().length > 0) && !line.strip().has_prefix("#")){
						has_lines = true;
						break;
					}
				}
				disabled = !has_lines;

				txt += get_dump_line(name, desc, disabled);
			}
		}
		
		if (file_exists(path_combine(files_path, "scoped-repositories.json"))){
			string names, errors;
			string cmd = "/usr/bin/python3 /usr/share/aptcarry/aptcarry-repositories.py manifest-names " + Shell.quote(files_path);
			if (exec_script_sync(cmd, out names, out errors) == 0){
				foreach(string line in names.split("\n")){
					string name = line.strip();
					if (name.length == 0 || file_exists(path_combine(files_path, name + ".list"))){ continue; }
					txt += get_dump_line(name, "Signed-By repository", false);
				}
			}
		}

		log_msg(txt);
	}

	private string get_dump_line(string name, string desc, bool disabled){

		string txt = "";
		
		bool is_available = false;
		bool is_installed = false;
		
		if (repos.has_key(name)){
			is_available = true;
			is_installed = repos[name].is_installed;
		}

		bool selected = !is_installed && !disabled;
		if (exclude_list.contains(name)){ selected = false; }

		txt += "NAME='%s'".printf(name);

		txt += ",DESC='%s'".printf(desc);
		
		txt += ",INST='%s'".printf(is_installed ? "1" : "0");

		txt += ",ACT='%s'".printf(selected ? "1" : "0");
			
		txt += ",SENS='%s'".printf(is_installed ? "0" : "1");

		txt += ",DIS='%s'".printf(disabled ? "1" : "0");
			
		txt += "\n";

		return txt;
	}
	
	public bool list_repos(){

		repos_sorted.foreach((repo) => {

			string txt = "";
			if (repo.type.length > 0){
				txt += "%s:".printf(repo.type);
			}
			txt += repo.name;
			
			txt = "%-40s".printf(txt);

			if (repo.description.length > 0){
				txt += " -- %s".printf(repo.description);
			}
			
			log_msg(txt);

			return true;
		});

		return true;
	}

	// save ---------------------------------------

	public bool save_repos(){

		log_msg(string.nfill(70,'-'));
		log_msg("%s: %s".printf(_("Backup"), Messages.TASK_REPOS));
		log_msg(string.nfill(70,'-'));

		init_backup_path();
		
		read_selections();

		string backup_file = path_combine(backup_path, "codename");
		file_write(backup_file, distro.codename);
		chmod(backup_file, "600");
		
		switch(distro.dist_type){
		case "fedora":
			return save_repos_fedora(backup_path + "/files");
		case "arch":
			return save_repos_arch(backup_path + "/files");
		case "debian":
			return save_repos_debian(backup_path + "/files");
		default:
			log_msg(_("Nothing to save"));
			return false;
		}
	}

	public bool save_repos_fedora(string backup_path){

		// NOT IMPLEMENTED

		log_msg(_("Not Implemented"));
		return false;
	}

	public bool save_repos_arch(string backup_path){

		bool status = true;

		foreach(var repo in repos_sorted){
	
			if (repo.is_installed && (repo.name.length > 0)){

				if (exclude_list.contains(repo.name)){ continue; }
				
				string backup_file = path_combine(backup_path, "%s.repo".printf(repo.name));
				
				bool ok = file_write(backup_file, repo.text);
				
				if (!ok){ status = false; continue; }
				
				chmod(backup_file, "600");
				log_msg("%s: %s".printf(_("Saved"), backup_file));
			}
		}

		bool ok = export_keys_arch(backup_path);
		if (!ok){ status = false; }

		if (status){
			log_msg(Messages.BACKUP_OK);
		}
		else{
			log_error(Messages.BACKUP_ERROR);
		}

		return status;
	}

	public bool save_repos_debian(string backup_path){
	
		bool ok, status = true;

		ok = save_repos_apt_launchpad(backup_path);
		if (!ok){ status = false; }
		
		ok = save_repos_apt_custom(backup_path);
		if (!ok){ status = false; }

		// scoped manifest (HTTPS sources with file-based Signed-By); honours selections
		ok = export_scoped_repos_debian(backup_path);
		if (!ok){ status = false; }

		// legacy apt.keys export; only used by a --legacy-repos restore
		ok = export_keys_debian(backup_path);
		if (!ok){ status = false; }
		
		if (status){
			log_msg(Messages.BACKUP_OK);
		}
		else{
			log_error(Messages.BACKUP_ERROR);
		}

		return status;
	}
	
	public bool save_repos_apt_launchpad(string backup_path) {

		string backup_file = path_combine(backup_path, "launchpad-ppas.list");

		string text = "\n# Comment-out or remove lines for unwanted items\n\n";

		foreach(var repo in repos_sorted){

			if (exclude_list.contains(repo.name)){ continue; }
	
			if (repo.is_installed && (repo.type == "lp")){
				
				text += "%s".printf(repo.name);
				
				if (repo.description.length > 0){
					text += " # %s".printf(repo.description);
				}
				
				text += "\n";
			}
		}

		bool ok = file_write(backup_file, text);

		if (ok){
			chmod(backup_file, "600");
			log_msg("%s: %s".printf(_("Saved"), backup_file.replace(basepath, "$basepath")));
		}

		return ok;
	}

	public bool save_repos_apt_custom(string backup_path) {

		bool status = true;
		
		foreach(var repo in repos_sorted){

			if (exclude_list.contains(repo.name)){ continue; }
			
			if (repo.is_installed && (repo.type == "") && (repo.list_file_path.length > 0)){

				string backup_name = file_basename(repo.list_file_path);
				string backup_file = path_combine(backup_path, backup_name);
				
				bool ok = file_copy(repo.list_file_path, backup_file, false);
				
				if (!ok){ status = false; continue; }
				
				string txt = file_read(backup_file);

				txt += "\n# aptik-desc: %s\n".printf(repo.description);
				
				ok = file_write(backup_file, txt);
				if (!ok){ status = false; continue; }

				chmod(backup_file, "600");
				log_msg("%s: %s".printf(_("Saved"), backup_file.replace(basepath, "$basepath")));
			}
		}

		return status;
	}

	// restore ---------------------------

	public bool restore_repos(){

		log_msg(string.nfill(70,'-'));
		log_msg("%s: %s".printf(_("Restore"), Messages.TASK_REPOS));
		log_msg(string.nfill(70,'-'));

		check_repos();

		if (!dir_exists(backup_path)) {
			string msg = "%s: %s".printf(Messages.DIR_MISSING, backup_path);
			log_error(msg);
			return false;
		}

		read_selections();

		switch(distro.dist_type){
		case "fedora":
			return restore_repos_fedora(backup_path + "/files");
		case "arch":
			return restore_repos_arch(backup_path + "/files");
		case "debian":
			return restore_repos_debian(backup_path + "/files");
		}

		return false;
	}

	public bool restore_repos_fedora(string backup_path){

		bool status = true;

		// add repos -------------------------------------
		
		// NOT IMPLEMENTED

		// update repos -------------------------------------
		
		string temp_file;
		bool ok = update_repos_fedora(out temp_file);
		if (!ok){ status = false; }
		
		return status;
	}

	public bool restore_repos_arch(string backup_path){

		bool status = true, ok = true;

		// add repos -------------------------------------
		
		var list = dir_list_names(backup_path, true);
		
		foreach(var backup_file in list){

			string file_name = file_basename(backup_file);
			
			if (file_name == "sources.list"){ continue; } // ignore debian file

			if (file_name == "installed.list"){ continue; } // ignore debian file

			if (file_name == "exclude.list"){ continue; } // ignore exclude file

			if (!file_name.has_suffix(".repo")){ continue; }

			string name = file_name.replace(".repo","");

			if (exclude_list.contains(name)){ continue; }

			if (name == "options"){ continue; }
			
			if (repos.has_key(name)){ continue; }

			string pacman_file = "/etc/pacman.conf";
			string pacman_text = file_read(pacman_file);
			string repo_text = file_read(backup_file);
			pacman_text += "\n%s\n".printf(repo_text);

			if (dry_run){
				log_msg("updated: %s".printf(pacman_file));
				ok = true;
			}
			else{
				ok = file_write(pacman_file, pacman_text);
				if (!ok){ status = false; continue; }
			}

			log_msg("%s: %s".printf(_("Added Repo"), name));
		}

		ok = import_keys_arch(backup_path);
		if (!ok){ status = false; }

		// update repos -------------------------------------
		
		string temp_file;
		ok = update_repos_arch(out temp_file);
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

	public bool restore_repos_debian(string backup_path){

		bool status = true, ok;

		// APT 3 removed apt-key. Refuse legacy mode before copying any sources.
		if (legacy_repos && !cmd_exists("apt-key")){
			log_error(_("Legacy repository restore is unavailable without apt-key. Use scoped restore instead."));
			return false;
		}

		// Require the installed helper before modifying any repository on a scoped restore.
		if (file_exists(path_combine(backup_path, "scoped-repositories.json")) &&
			(!file_exists("/usr/share/aptcarry/aptcarry-repositories.py") || !file_exists("/usr/bin/python3"))){
			log_error(_("Install AptCarry and its dependencies before restoring scoped repositories."));
			return false;
		}

		// 1. Custom .list files are copied as-is (unscoped), so they are restored only in
		//    legacy mode; otherwise they are reported and left for manual review.
		if (legacy_repos){
			ok = restore_repos_apt_custom(backup_path);
			if (!ok){ status = false; }
		}
		else{
			int count = count_custom_repo_files_debian(backup_path);
			if (count > 0){
				log_msg(_("Skipped %d raw custom .list file(s). Eligible sources may still be restored from scoped-repositories.json; review only sources not restored by the manifest.").printf(count));
				log_msg(string.nfill(70,'-'));
			}
		}

		// 2. Launchpad PPAs; add-apt-repository adds them for the current release.
		if (file_exists(path_combine(backup_path, "launchpad-ppas.list"))){
			ok = restore_repos_apt_launchpad(backup_path);
			if (!ok){ status = false; }
		}

		// 3. Scoped repositories (HTTPS + file-based Signed-By), verified against installed keys.
		if (file_exists(path_combine(backup_path, "scoped-repositories.json"))){
			ok = restore_scoped_repos_debian(backup_path);
			if (!ok){ status = false; }
		}
		else{
			log_msg(_("No scoped repository manifest in this backup (made by legacy Aptik); skipping scoped restore"));
			log_msg(string.nfill(70,'-'));
		}

		// 4. Keys (legacy mode only), then refresh package information.
		if (legacy_repos){
			ok = import_keys_debian(backup_path);
			if (!ok){ status = false; }

			ok = import_missing_keys_debian(false); // runs apt-get update first
			if (!ok){ status = false; }
		}
		else{
			string temp_file;
			ok = update_repos_debian(out temp_file);
			if (!ok){ status = false; }
		}

		if (status){
			log_msg(Messages.RESTORE_OK);
		}
		else{
			log_error(Messages.RESTORE_ERROR);
		}

		return status;
	}

	private int count_custom_repo_files_debian(string backup_path){

		int count = 0;

		foreach(string backup_file in dir_list_names(backup_path, true)){

			string name = file_basename(backup_file);

			if (!name.has_suffix(".list")){ continue; }
			if ((name == "sources.list") || (name == "launchpad-ppas.list") || (name == "exclude.list")){ continue; }
			if (exclude_list.contains(name.replace(".list",""))){ continue; }

			count++;
		}

		return count;
	}
	
	public bool restore_repos_apt_launchpad(string backup_path) {

		bool status = true;
		
		string backup_file = path_combine(backup_path, "launchpad-ppas.list");

		if (!file_exists(backup_file)) {
			
			string msg = "%s: %s".printf(Messages.FILE_MISSING, backup_file);
			log_error(msg);
			return false;
		}

		// Read and validate names first: the file comes from a backup and its lines end up
		// in a shell command, so only well-formed Launchpad names are accepted.
		var names = new Gee.ArrayList<string>();

		foreach(string line in file_read(backup_file).split("\n")){

			if (line.strip().length == 0) { continue; }
			
			if (line.strip().has_prefix("#")) { continue; }

			string name = line.split("#",2)[0].strip();

			if (name.length == 0){ continue; }

			if (exclude_list.contains(name)){ continue; }
			
			if (repos.has_key(name)){ continue; }

			if (regex_match("""^[a-z0-9][a-z0-9+._-]*/[a-z0-9][a-z0-9+._-]*$""", name) == null){
				log_error("%s: %s".printf(_("Skipping invalid PPA name"), name));
				status = false;
				continue;
			}

			if (!names.contains(name)){ names.add(name); }
		}

		if (names.size == 0){ return status; } // nothing to add

		// Launchpad PPAs publish Ubuntu packages, not Debian packages.
		// Require evidence of an Ubuntu base (including Ubuntu-based Mint).
		bool ubuntu_base = (distro.dist_id.down() == "ubuntu");
		foreach (string line in file_read("/etc/os-release").split("\n")){
			if (line.has_prefix("UBUNTU_CODENAME=")){
				string value = line.substring("UBUNTU_CODENAME=".length).strip().replace("\"", "");
				if (value.length > 0){ ubuntu_base = true; }
			}
			else if (line.has_prefix("ID_LIKE=")){
				string value = line.substring("ID_LIKE=".length).strip().replace("\"", "");
				foreach (string id in value.split(" ")){
					if (id == "ubuntu"){ ubuntu_base = true; }
				}
			}
		}
		if (!ubuntu_base){
			log_msg(_("Skipping Ubuntu PPAs on a non-Ubuntu system. Review Debian-compatible alternatives manually."));
			return status;
		}

		if (!check_package_installed_debian("software-properties-common")){
			install_package_debian("software-properties-common");
		}

		if (!cmd_exists("add-apt-repository") && !dry_run){
			
			log_error("%s: %s".printf(_("Missing command"), "add-apt-repository"));
			log_error(_("Install required packages and try again"));
			return false; // exit method
		}

		bool use_n_switch = false;
		
		string std_out, std_err;
		exec_script_sync("add-apt-repository --help", out std_out, out std_err);

		if (std_out.contains("-n,")){
			use_n_switch = true;
		}

		foreach(string name in names){

			log_msg("%s: %s\n".printf(_("Repo"), name));
			
			string cmd = "add-apt-repository -y";

			if (use_n_switch){
				cmd += " -n";
			}
			
			cmd += " %s".printf(Shell.quote("ppa:" + name));

			int retval = 0;
		
			if (dry_run){
				log_msg("$ %s".printf(cmd));
			}
			else{
				log_debug("$ %s".printf(cmd));
				retval = Posix.system(cmd);
				if (retval != 0){ status = false; }
			}
		
			log_msg(string.nfill(70,'-'));
		}
		
		return status;
	}

	public bool restore_repos_apt_custom(string backup_path) {

		bool status = true, ok;

		string codename = "";
		string codename_file = path_combine(file_parent(backup_path), "codename");
		if (!file_exists(codename_file)){ codename_file = path_combine(backup_path, "codename"); }
		if (file_exists(codename_file)){
			codename = file_read(codename_file).strip();
		}

		var list = dir_list_names(backup_path, true);
		
		foreach(string backup_file in list){

			string name = file_basename(backup_file);

			if (name == "sources.list"){ continue; }

			if (name == "launchpad-ppas.list"){ continue; }

			if (name == "exclude.list"){ continue; }

			if (!name.has_suffix(".list")){ continue; }

			name = name.replace(".list","");

			if (exclude_list.contains(name)){ continue; }

			string txt = file_read(backup_file);

			if ((codename.length > 0) && (name.contains(codename) || txt.contains(codename))){
				
				if ((distro.codename.length == 0) || (codename != distro.codename)){
					
					log_msg("%s: %s\n".printf(_("Repo"), name)); 
					log_error("%s: %s".printf(_("Skipping File"), backup_file));
					log_error(_("This repo is meant for another OS release and cannot be added to this system"));
					log_error("Release-Repo: %s, Release-Current: %s".printf(codename, distro.codename));
					log_msg(string.nfill(70,'-'));
					continue;
				}
			}

			if (repos.has_key(name)){ continue; }

			if (has_embedded_repo_credentials(txt)){
				log_msg("%s: %s\n".printf(_("Repo"), name));
				log_error("%s: %s".printf(_("Skipping File"), backup_file));
				log_error(_("Refusing repository URI with embedded credentials; use protected APT auth.conf configuration instead"));
				log_msg(string.nfill(70,'-'));
				status = false;
				continue;
			}

			log_msg("%s: %s\n".printf(_("Repo"), name)); 

			string list_name = file_basename(backup_file);
			string list_file = path_combine("/etc/apt/sources.list.d", list_name);

			if (dry_run){
				log_msg("cp: '%s' -> '%s'".printf(backup_file, list_file));
				log_msg("%s: %s".printf(_("Installed"), list_file));
				log_msg(string.nfill(70,'-'));
				continue;
			}

			ok = file_copy(backup_file, list_file, false);
			
			if (!ok){ status = false; }
			else{
				txt = file_read(list_file);
				ok = file_write(list_file, txt) && chmod(list_file, "644");
				if (!ok){ status = false; }
				else{
					log_msg("%s: %s".printf(_("Installed"), list_file));
				}
			}

			log_msg(string.nfill(70,'-'));
		}

		return status;
	}

	private static bool has_embedded_repo_credentials(string? txt){
		if (txt == null){ return false; }

		foreach (string raw_line in txt.split("\n")){
			string line = raw_line;
			int hash = line.index_of_char('#');
			if (hash >= 0){ line = line.substring(0, hash); }
			line = line.strip();
			if (line.length == 0){ continue; }

			string rest = "";
			if (line.has_prefix("deb-src ") || line.has_prefix("deb-src\t")){
				rest = line.substring(7).strip();
			}
			else if (line.has_prefix("deb ") || line.has_prefix("deb\t")){
				rest = line.substring(3).strip();
			}
			else{
				continue;
			}

			if (rest.has_prefix("[")){
				int close = rest.index_of_char(']');
				if (close < 0){ continue; }
				rest = rest.substring(close + 1).strip();
			}

			int end = -1;
			for (int i = 0; i < rest.length; i++){
				if (rest[i] == ' ' || rest[i] == '\t'){
					end = i;
					break;
				}
			}
			string uri = (end >= 0) ? rest.substring(0, end) : rest;

			int scheme_sep = uri.index_of("://");
			if (scheme_sep < 0){ continue; }
			string authority = uri.substring(scheme_sep + 3);
			for (int i = 0; i < authority.length; i++){
				char ch = authority[i];
				if (ch == '/' || ch == '?' || ch == '#'){
					authority = authority.substring(0, i);
					break;
				}
			}
			if (authority.index_of_char('@') >= 0){
				return true;
			}
		}

		return false;
	}

	public bool check_package_installed_debian(string pkgname){

		string cmd = "dpkg -s %s 2>/dev/null | grep Status | grep installed > /dev/null".printf(pkgname);
		
		int retval = Posix.system(cmd);

		return (retval == 0);
	}
	
	public bool install_package_debian(string pkgname){

		string cmd = "apt-get install -y %s".printf(pkgname);

		int retval = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			retval = Posix.system(cmd);
		}

		log_msg(string.nfill(70,'-'));

		return (retval == 0);
	}
	
	// keys ------------------------------------

	public bool import_keys(string basepath){

		
		
		if (!dir_exists(backup_path)) {
			string msg = "%s: %s".printf(Messages.DIR_MISSING, backup_path);
			log_error(msg);
			return false;
		}

		switch(distro.dist_type){
		case "fedora":
			return import_keys_fedora(backup_path);
		case "arch":
			return import_keys_arch(backup_path);
		case "debian":
			return import_keys_debian(backup_path);
		}

		return false;
	}

	public bool import_keys_fedora(string backup_path){

		// NOT IMPLEMENTED

		log_msg(_("Not Implemented"));
		return false;
	}

	public bool export_keys_arch(string backup_path){

		if (!cmd_exists("pacman-key")){
			log_error("%s: %s".printf(_("Missing command"), "pacman-key"));
			log_error(_("Install required packages and try again"));
			return false; // exit method
		}

		string backup_file = path_combine(backup_path, "pacman.keys");

		file_delete(backup_file); // delete existing

		string cmd = "pacman-key -e > '%s'".printf(escape_single_quote(backup_file));

		int retval = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			retval = Posix.system(cmd);
		}
		
		if (file_exists(backup_file)){
			log_msg("%s: %s".printf(_("Keys exported"), backup_file));
			log_msg(string.nfill(70,'-'));
		}
		else{
			log_error(_("Failed to export keys"));
			log_error(string.nfill(70,'-'));
		}

		return (retval == 0);
	}
	
	public bool import_keys_arch(string backup_path){

		if (!cmd_exists("pacman-key")){
			log_error("%s: %s".printf(_("Missing command"), "pacman-key"));
			log_error(_("Install required packages and try again"));
			return false; // exit method
		}

		string backup_file = path_combine(backup_path, "pacman.keys");

		if (!file_exists(backup_file)){
			return true;
		}

		string cmd = "pacman-key --add '%s'".printf(escape_single_quote(backup_file));

		int retval = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			retval = Posix.system(cmd);
		}
		
		if (retval == 0){
			log_msg("%s: %s".printf(_("Keys imported"), backup_file));
			log_msg(string.nfill(70,'-'));
		}
		else{
			log_error(_("Error while importing keys"));
			log_error(string.nfill(70,'-'));
		}

		return (retval == 0);
	}

	public bool export_scoped_repos_debian(string backup_path){
		return run_scoped_helper("backup", backup_path);
	}

	public bool restore_scoped_repos_debian(string backup_path){
		return run_scoped_helper("restore", backup_path);
	}

	// Runs the scoped repository helper. Selections (exclude list) are passed by name.
	private bool run_scoped_helper(string action, string backup_path){

		string helper = "/usr/share/aptcarry/aptcarry-repositories.py";

		if (!file_exists(helper)){
			log_error("%s: %s".printf(Messages.FILE_MISSING, helper));
			return false;
		}

		string cmd = "/usr/bin/python3 %s %s %s".printf(Shell.quote(helper), action, Shell.quote(backup_path));

		foreach(string name in exclude_list){
			cmd += " --exclude %s".printf(Shell.quote(name));
		}

		if (dry_run){
			log_msg("$ %s".printf(cmd));
			return true;
		}

		log_debug("$ %s".printf(cmd));
		return (Posix.system(cmd) == 0);
	}

	public bool export_keys_debian(string backup_path){

		// apt-key no longer ships with current APT releases. The scoped manifest does not
		// need it, so a missing apt-key only skips this legacy export.
		if (!cmd_exists("apt-key")){
			log_msg(_("apt-key not found: skipping legacy key export (apt.keys)"));
			return true;
		}

		string backup_file = path_combine(backup_path, "apt.keys");

		file_delete(backup_file);

		string cmd = "apt-key exportall > '%s'".printf(escape_single_quote(backup_file));

		int retval = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			retval = Posix.system(cmd);
		}
		
		if (retval == 0){
			log_msg("%s: %s".printf(_("Keys exported"), backup_file));
		}
		else{
			log_error(_("Error while exporting keys"));
		}

		return (retval == 0);
	}
	
	public bool import_keys_debian(string backup_path){

		if (!legacy_repos){
			log_error(_("Global APT key import is disabled. Install vendor-provided keyrings manually, or use --legacy-repos for the legacy behaviour (trusts the backup)."));
			return false;
		}

		if (!cmd_exists("apt-key")){
			log_error("%s: %s".printf(_("Missing command"), "apt-key"));
			log_error(_("Install required packages and try again"));
			return false; // exit method
		}

		string backup_file = path_combine(backup_path, "apt.keys");

		if (!file_exists(backup_file)){
			return true;
		}

		string cmd = "apt-key add '%s'".printf(escape_single_quote(backup_file));

		int retval = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			retval = Posix.system(cmd);
		}
		
		if (retval == 0){
			log_msg("%s: %s".printf(_("Keys imported"), backup_file));
		}
		else{
			log_error(_("Error while importing keys"));
		}

		return (retval == 0);
	}
	
	// missing keys  ----------------------------
	
	public bool import_missing_keys(bool show_message){

		switch(distro.dist_type){
		case "fedora":
			log_error("%s".printf(_("NOT SUPPORTED")));
			return false;
		case "arch":
			log_error("%s".printf(_("NOT SUPPORTED")));
			return false;
		case "debian":
			return import_missing_keys_debian(show_message);
		}

		return false;
	}

	public bool import_missing_keys_debian(bool show_message){

		if (!legacy_repos){
			log_error(_("Automatic key retrieval is disabled. Verify repository signing keys with the vendor, or use --legacy-repos for the legacy behaviour (fetches keys from a keyserver)."));
			return false;
		}

		if (!cmd_exists("apt-key")){
			log_error("%s: %s".printf(_("Missing command"), "apt-key"));
			log_error(_("Install required packages and try again"));
			return false; // exit method
		}

		bool ok = true;

		string temp_file;
		update_repos_debian(out temp_file);

		if (!file_exists(temp_file)){ return true; }

		string txt = file_read(temp_file);

		if (txt.contains("NO_PUBKEY")){
			log_msg(_("Importing missing apt keys..."));
			log_msg(string.nfill(70,'-'));
		}

		var keys_added = new Gee.ArrayList<string>();

		foreach(string line in txt.split("\n")){
			
			if (line.strip().length == 0){ continue; }
			if (!line.contains("NO_PUBKEY")){ continue; }

			var match = regex_match("""NO_PUBKEY ([0-9A-Za-z]*)""", line);
			
			if (match != null){
				
				string key = match.fetch(1);

				if (!cmd_exists("apt-key")){
					log_error("%s: %s".printf(_("Missing command"), "apt-key"));
					log_error(_("Install required packages and try again"));
					return false; // exit method
				}

				if (keys_added.contains(key)){ continue; }
				keys_added.add(key);

				string cmd = "apt-key adv --keyserver keyserver.ubuntu.com --recv-keys %s".printf(key);

				int retval = 0;
		
				if (dry_run){
					log_msg("$ %s".printf(cmd));
				}
				else{
					log_debug("$ %s".printf(cmd));
					retval = Posix.system(cmd);
				}
		
				if (retval != 0){
					ok = false;
				}

				log_msg(string.nfill(70,'-'));
			}
		}

		if (keys_added.size > 0){

			if (ok){
				log_msg(_("Missing apt keys imported successfully"));
			}
			
			if (!update_repos_debian(out temp_file)){
				ok = false;
			}
		}
		else{
			if (show_message){
				log_msg(_("No missing apt keys"));
			}
		}

		log_msg(string.nfill(70,'-'));

		return ok;
	}

	// update ----------------------

	public bool update_repos(){

		string temp_file = "";
		
		switch(distro.dist_type){
		case "fedora":
			return update_repos_fedora(out temp_file);
		case "arch":
			return update_repos_arch(out temp_file);
		case "debian":
			return update_repos_debian(out temp_file);
		}

		temp_file = "";

		return false;
	}

	public bool update_repos_fedora(out string temp_file){

		log_msg("%s\n".printf(_("Updating package information...")));
		
		temp_file = get_temp_file_path();
		log_debug(temp_file);

		string cmd = distro.package_manager;
		cmd += " check-update | tee '%s'".printf(escape_single_quote(temp_file));
		log_debug(cmd);
		
		int status = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			status = Posix.system(cmd);
		}

		return (status == 0);
	}

	public bool update_repos_arch(out string temp_file){

		log_msg("%s\n".printf(_("Updating package information...")));
		
		temp_file = get_temp_file_path();
		log_debug(temp_file);

		string cmd = distro.package_manager;
		cmd += " -Sy | tee '%s'".printf(escape_single_quote(temp_file));
		log_debug(cmd);
		
		int status = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			status = Posix.system(cmd);
		}

		return (status == 0);
	}

	public bool update_repos_debian(out string temp_file){
	
		log_msg("%s\n".printf(_("Updating package information...")));
		
		temp_file = get_temp_file_path();
		log_debug(temp_file);

		string cmd = distro.package_manager;
		cmd = "bash -o pipefail -c %s".printf(Shell.quote("apt-get update 2>&1 | tee " + Shell.quote(temp_file)));
		log_debug(cmd);
		
		int status = 0;
		
		if (dry_run){
			log_msg("$ %s".printf(cmd));
		}
		else{
			log_debug("$ %s".printf(cmd));
			status = Posix.system(cmd);
		}

		return (status == 0);
	}
}

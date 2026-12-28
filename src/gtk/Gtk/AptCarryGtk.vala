/*
 * AptCarryGtk.vala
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
using Gtk;
using Gee;
using Json;

using TeeJee.Logging;
using TeeJee.FileSystem;
using TeeJee.JsonHelper;
using TeeJee.ProcessHelper;
using TeeJee.System;
using TeeJee.Misc;
using TeeJee.GtkHelper;

public const string AppName = "AptCarry";
public const string AppShortName = "aptcarry-gtk";
public const string AppVersion = "1.0.0~dev4";
public const string AptCarryVersionRequired = "18.08.0";
public const string AppAuthor = "Tony George";
public const string AppAuthorEmail = "teejeetech@gmail.com";

const string GETTEXT_PACKAGE = "";
const string LOCALE_DIR = "/usr/share/locale";

extern void exit(int exit_code);

public AptCarryGtk App;

public class AptCarryGtk : GLib.Object {

	public LinuxDistro distro = null;
	public string basepath = "";

	public Mode mode = Mode.BACKUP;

	public GUIMode guimode = GUIMode.EASY;
	
	public bool include_repos = true;
	public bool include_cache = true;
	public bool include_packages = true;
	public bool include_users = true;
	public bool include_groups = true;
	public bool include_home = true;
	public bool include_mounts = true;
	public bool include_icons = true;
	public bool include_themes = true;
	public bool include_fonts = true;
	public bool include_dconf = true;
	public bool include_cron = true;
	public bool include_files = true;
	public bool include_scripts = false;

	public bool exclude_pkg_icons = false;
	public bool exclude_pkg_themes = false;
	public bool exclude_pkg_fonts = false;
	public bool include_pkg_foreign = false;

	public bool exclude_home_encrypted = true;
	public bool exclude_home_hidden = false;

	public bool message_shown = false;

	public bool redist = false;

	public MainWindow main_window;
	public string ui_theme = "system";

	public static int main (string[] args) {
		
		set_locale();

		// Keep GTK in the logged-in user session on both Wayland and X11.
		if (Posix.geteuid() == 0){
			stderr.printf("Run aptcarry-gtk as your desktop user; administrative tasks use PolicyKit.\n");
			return 1;
		}
		Posix.umask(0077);
		bool smoke_test = false;
		int smoke_status = 1;
		foreach (string arg in args){
			if (arg == "--display-smoke-test"){ smoke_test = true; }
		}
		if (!Gtk.init_check(ref args)){
			stderr.printf("AptCarry requires a working Wayland or X11 graphical session.\n");
			return 1;
		}

		init_tmp(AppShortName);

		IconManager.init(args, AppShortName);

		App = new AptCarryGtk();
		App.load_settings();
		App.apply_host_capabilities();
		App.apply_ui_theme();
		App.parse_arguments(args);
		
		var window = new MainWindow();
		window.destroy.connect(Gtk.main_quit);
		window.show_all();

		App.main_window = window;
		App.connect_appearance_portal.begin();

		if (smoke_test){
			Timeout.add(1500, () => {
				stdout.printf("AptCarry display backend: %s\n", Gdk.Display.get_default().get_type().name());
				stdout.printf("AptCarry host family: %s\n", App.distro.dist_type);
				bool appearance_ok = App.smoke_test_appearance();
				stdout.printf("GUI theme preference smoke: %s\n", appearance_ok ? "OK" : "FAILED");
				bool capabilities = window.smoke_test_capabilities() && appearance_ok;
				if (!capabilities || !window.smoke_start_command(true)){
					window.destroy();
					return false;
				}
				bool tested_failure = false;
				int attempts = 0;
				Timeout.add(200, ()=>{
					int code = window.get_status();
					if (code == -1 && attempts++ < 40){ return true; }
					if (!tested_failure && code == 1){
						tested_failure = true;
						attempts = 0;
						if (window.smoke_start_command(false)){ return true; }
					}
					else if (tested_failure && code == 0){
						smoke_status = 0;
					}
					stdout.printf("GUI command status smoke: %s\n", smoke_status == 0 ? "OK" : "FAILED");
					window.destroy();
					return false;
				});
				return false;
			});
		}
		//start event loop
		Gtk.main();

		if (!smoke_test){ App.save_settings(); }

		//App.exit_app();

		return smoke_test ? smoke_status : 0;
	}

	public AptCarryGtk(){
		
		distro = new LinuxDistro();
	}

	// Return the reason a category is unavailable, or an empty string.
	public string unavailable_reason(string category){
		if (category == "repos" && !distro.has_repo_backend()){ return _("Repository migration is unavailable on this host"); }
		if (category == "packages"){
			if (!distro.has_package_backend()){ return _("No supported package backend on this Linux host"); }
		}
		if (category == "cache" && !distro.has_cache_backend()){ return _("Package cache migration is unavailable on this host"); }
		if (category == "installer" && (distro.dist_type != "debian" || !distro.has_package_backend() || !cmd_exists("aptcarry-gen"))){ return _("Optional installer generator is unavailable"); }
		string[] tools = {};
		switch (category){
		case "cron": tools = {"crontab", "rsync"}; break;
		case "dconf": tools = {"dconf", "su"}; break;
		case "mounts": tools = {"mount", "umount", "lsblk"}; break;
		case "fonts": tools = {"rsync", "fc-cache"}; break;
		case "home": case "files": tools = {"tar", "gzip", "pv", "du"}; break;
		case "themes": case "icons": tools = {"tar", "gzip"}; break;
		case "users": tools = {"useradd", "usermod"}; break;
		case "groups": tools = {"groupadd", "groupmod"}; break;
		case "cache": tools = {"rsync"}; break;
		}
		foreach (string tool in tools){
			if (!cmd_exists(tool)){ return _("Missing command") + ": " + tool; }
		}
		if (category == "home" || category == "files"){
			if (!file_exists("/usr/bin/python3") || !file_exists("/usr/share/aptcarry/aptcarry-archives.py")){
				return _("Installed archive helper or Python 3 is missing");
			}
		}
		return "";
	}

	public bool category_available(string category){
		return unavailable_reason(category).length == 0;
	}

	public void apply_host_capabilities(){
		if (!category_available("repos")){ include_repos = false; }
		if (!category_available("packages")){ include_packages = false; }
		if (!category_available("cache")){ include_cache = false; }
		if (!category_available("cron")){ include_cron = false; }
		if (!category_available("dconf")){ include_dconf = false; }
		if (!category_available("mounts")){ include_mounts = false; }
		if (!category_available("fonts")){ include_fonts = false; }
		if (!category_available("home")){ include_home = false; }
		if (!category_available("files")){ include_files = false; }
		if (!category_available("themes")){ include_themes = false; }
		if (!category_available("icons")){ include_icons = false; }
		if (!category_available("users")){ include_users = false; }
		if (!category_available("groups")){ include_groups = false; }
		if (!category_available("installer")){ redist = false; }
	}

	private static void set_locale() {
		
		Intl.setlocale(GLib.LocaleCategory.MESSAGES, "aptcarry-gtk");
		Intl.textdomain(GETTEXT_PACKAGE);
		Intl.bind_textdomain_codeset(GETTEXT_PACKAGE, "utf-8");
		Intl.bindtextdomain(GETTEXT_PACKAGE, LOCALE_DIR);
	}

	public bool parse_arguments(string[] args) {
		
		// parse options
		for (int k = 1; k < args.length; k++) // Oth arg is app path
		{
			switch (args[k].down()) {
			case "--display-smoke-test":
				break;
			case "--debug":
				LOG_DEBUG = true;
				break;
				
			case "--help":
			case "--h":
			case "-h":
				log_msg(help_message());
				exit(0);
				return true;
				
			default:
				// unknown option; show help and exit
				log_error("%s: %s".printf(_("Unknown option"), args[k]));
				log_msg(help_message());
				exit(1);
				return false;
			}
		}

		return true;
	}

	public static string help_message() {
		
		string msg = "\n" + AppName + " v" + AppVersion + " by %s (%s)".printf(AppAuthor, AppAuthorEmail) + "\n";
		msg += "\n";
		msg += _("Syntax") + ": aptcarry-gtk [options]\n";
		msg += "\n";
		msg += _("Options") + ":\n";
		msg += "\n";
		msg += "  --debug      " + _("Print debug information") + "\n";
		msg += "  --h[elp]     " + _("Show all options") + "\n";
		msg += "\n";
		return msg;
	}

	public void copy_deb_file(string src_file){
		
		string backup_debs = path_combine(basepath, "debs/files");
		dir_create(backup_debs);
		chmod(backup_debs, "700");
		
		string file_name = file_basename(src_file);
		string dest_file = path_combine(backup_debs, file_name);
		file_copy(src_file, dest_file);
		
		chmod(dest_file, "600");
	}
	
	// settings ---------------------------------

	// GTK keeps ownership of the desktop's theme, icons and fonts. The
	// optional settings portal supplies the cross-desktop color preference.
	private const string APPEARANCE_NAMESPACE = "org.freedesktop.appearance";
	private const string PORTAL_NAME = "org.freedesktop.portal.Desktop";
	private DBusProxy? appearance_portal = null;
	private uint portal_scheme = 0;
	private uint portal_revision = 0;

	public void apply_ui_theme(){
		var settings = Gtk.Settings.get_default();
		if (settings == null){ return; }
		if (ui_theme == "dark" || ui_theme == "light"){
			settings.gtk_application_prefer_dark_theme = ui_theme == "dark";
		}
		else if (portal_scheme == 1 || portal_scheme == 2){
			settings.gtk_application_prefer_dark_theme = portal_scheme == 1;
		}
		else {
			// Older/minimal sessions still use GTK's native theme settings.
			settings.reset_property("gtk-application-prefer-dark-theme");
		}
	}

	private static uint decode_portal_scheme(GLib.Variant value){
		// Read() historically wraps the value twice; SettingChanged wraps once.
		GLib.Variant current = value;
		while (current.get_type_string() == "v"){
			current = current.get_variant();
		}
		if (current.get_type_string() != "u"){ return 0; }
		uint scheme = current.get_uint32();
		return scheme <= 2 ? scheme : 0;
	}

	private void update_portal_scheme(uint scheme){
		portal_scheme = scheme;
		// Explicit light/dark selections always take precedence.
		if (ui_theme == "system"){ apply_ui_theme(); }
	}

	private async void connect_appearance_portal(){
		try {
			var proxy = yield DBusProxy.create_for_bus(BusType.SESSION,
				DBusProxyFlags.DO_NOT_LOAD_PROPERTIES, null, PORTAL_NAME,
				"/org/freedesktop/portal/desktop", "org.freedesktop.portal.Settings", null);
			appearance_portal = proxy;
			proxy.g_signal.connect((sender_name, signal_name, parameters)=>{
				if (signal_name != "SettingChanged" || parameters.get_type_string() != "(ssv)"){ return; }
				if (parameters.get_child_value(0).get_string() != APPEARANCE_NAMESPACE ||
					parameters.get_child_value(1).get_string() != "color-scheme"){ return; }
				portal_revision++;
				update_portal_scheme(decode_portal_scheme(parameters.get_child_value(2)));
			});
			proxy.notify["g-name-owner"].connect(()=>{
				portal_revision++;
				update_portal_scheme(0);
				refresh_portal_scheme.begin();
			});
			refresh_portal_scheme.begin();
		}
		catch (GLib.Error e){
			// The portal is optional; a missing session bus must not prevent startup.
			update_portal_scheme(0);
		}
	}

	private async void refresh_portal_scheme(){
		var proxy = appearance_portal;
		if (proxy == null || proxy.get_name_owner() == null){ return; }
		uint revision = ++portal_revision;
		uint scheme = 0;
		try {
			var reply = yield proxy.call("Read", new GLib.Variant("(ss)",
				APPEARANCE_NAMESPACE, "color-scheme"), DBusCallFlags.NONE, 2000, null);
			if (reply.get_type_string() == "(v)"){
				scheme = decode_portal_scheme(reply.get_child_value(0));
			}
		}
		catch (GLib.Error e){
			// Unsupported settings interfaces and timeouts fall back to GTK.
		}
		// Never overwrite a newer SettingChanged signal or a new portal owner.
		if (revision == portal_revision){ update_portal_scheme(scheme); }
	}

	private bool smoke_test_appearance(){
		var settings = Gtk.Settings.get_default();
		if (settings == null){ return false; }
		string previous_theme = ui_theme;
		uint previous_scheme = portal_scheme;
		bool ok = decode_portal_scheme(new GLib.Variant.uint32(0)) == 0
			&& decode_portal_scheme(new GLib.Variant.variant(new GLib.Variant.uint32(1))) == 1
			&& decode_portal_scheme(new GLib.Variant.variant(new GLib.Variant.variant(new GLib.Variant.uint32(2)))) == 2
			&& decode_portal_scheme(new GLib.Variant.uint32(99)) == 0
			&& decode_portal_scheme(new GLib.Variant.string("invalid")) == 0;
		ui_theme = "system";
		update_portal_scheme(1);
		ok = ok && settings.gtk_application_prefer_dark_theme;
		update_portal_scheme(2);
		ok = ok && !settings.gtk_application_prefer_dark_theme;
		ui_theme = "dark";
		apply_ui_theme();
		update_portal_scheme(2);
		ok = ok && settings.gtk_application_prefer_dark_theme;
		ui_theme = "light";
		apply_ui_theme();
		update_portal_scheme(1);
		ok = ok && !settings.gtk_application_prefer_dark_theme;
		ui_theme = previous_theme;
		portal_scheme = previous_scheme;
		apply_ui_theme();
		return ok;
	}

	public void save_settings(){
		save_param(ConfigParam.UI_THEME, ui_theme);

		save_param(ConfigParam.BASEPATH, basepath);

		save_param(ConfigParam.INC_REPOS, include_repos.to_string());
		save_param(ConfigParam.INC_CACHE, include_cache.to_string());
		save_param(ConfigParam.INC_PACKAGES, include_packages.to_string());
		save_param(ConfigParam.INC_USERS, include_users.to_string());
		save_param(ConfigParam.INC_GROUPS, include_groups.to_string());
		save_param(ConfigParam.INC_HOME, include_home.to_string());
		save_param(ConfigParam.INC_MOUNTS, include_mounts.to_string());
		save_param(ConfigParam.INC_ICONS, include_icons.to_string());
		save_param(ConfigParam.INC_THEMES, include_themes.to_string());
		save_param(ConfigParam.INC_FONTS, include_fonts.to_string());
		save_param(ConfigParam.INC_DCONF, include_dconf.to_string());
		save_param(ConfigParam.INC_CRON, include_cron.to_string());
		save_param(ConfigParam.INC_FILES, include_files.to_string());
		save_param(ConfigParam.INC_SCRIPTS, include_scripts.to_string());

		save_param(ConfigParam.MESSAGE_SHOWN, message_shown.to_string());

		save_param(ConfigParam.EXC_PKG_ICONS, exclude_pkg_icons.to_string());
		save_param(ConfigParam.EXC_PKG_THEMES, exclude_pkg_themes.to_string());
		save_param(ConfigParam.EXC_PKG_FONTS, exclude_pkg_fonts.to_string());
		save_param(ConfigParam.EXC_PKG_FOREIGN, include_pkg_foreign.to_string());

		save_param(ConfigParam.EXC_HOME_ENC, exclude_home_encrypted.to_string());
		save_param(ConfigParam.EXC_HOME_HIDDEN, exclude_home_hidden.to_string());

		save_param(ConfigParam.MODE, ((int)mode).to_string());
		save_param(ConfigParam.GUIMODE, ((int)guimode).to_string());
		save_param(ConfigParam.REDIST, redist.to_string());
	}

	public void save_param(ConfigParam param, string param_value){

		var app_config_path = path_combine(get_user_home(), ".config/aptcarry");
		
		var param_file = path_combine(app_config_path, param.to_string().replace("CONFIG_PARAM_",""));
		file_write(param_file, param_value);
	}

	public void load_settings(){

		basepath = load_param(ConfigParam.BASEPATH, "");
		ui_theme = load_param(ConfigParam.UI_THEME, "system");
		if (ui_theme != "system" && ui_theme != "light" && ui_theme != "dark"){ ui_theme = "system"; }

		// Non-Debian package migration is opt-in; inherited backends are experimental.
		bool default_packages = distro.dist_type == "debian";
		include_repos    = load_param_bool(ConfigParam.INC_REPOS,    default_packages);
		include_cache    = load_param_bool(ConfigParam.INC_CACHE,    default_packages);
		include_packages = load_param_bool(ConfigParam.INC_PACKAGES, default_packages);
		include_users    = load_param_bool(ConfigParam.INC_USERS,    true);
		include_groups   = load_param_bool(ConfigParam.INC_GROUPS,   true);
		include_home     = load_param_bool(ConfigParam.INC_HOME,     true);
		include_mounts   = load_param_bool(ConfigParam.INC_MOUNTS,   true);
		include_icons    = load_param_bool(ConfigParam.INC_ICONS,    true);
		include_themes   = load_param_bool(ConfigParam.INC_THEMES,   true);
		include_fonts    = load_param_bool(ConfigParam.INC_FONTS,    true);
		include_dconf    = load_param_bool(ConfigParam.INC_DCONF,    true);
		include_cron     = load_param_bool(ConfigParam.INC_CRON,     true);
		include_files    = load_param_bool(ConfigParam.INC_FILES,    true);
		// Execution consent is per session, never restored from a saved preference.
		include_scripts = false;

		exclude_pkg_icons   = load_param_bool(ConfigParam.EXC_PKG_ICONS,   false);
		exclude_pkg_themes  = load_param_bool(ConfigParam.EXC_PKG_THEMES,  false);
		exclude_pkg_fonts   = load_param_bool(ConfigParam.EXC_PKG_FONTS,   false);
		include_pkg_foreign = load_param_bool(ConfigParam.EXC_PKG_FOREIGN, false);

		message_shown = load_param_bool(ConfigParam.MESSAGE_SHOWN, false);

		exclude_home_encrypted = load_param_bool(ConfigParam.EXC_HOME_ENC, true);
		exclude_home_hidden = load_param_bool(ConfigParam.EXC_HOME_HIDDEN, false);

		mode    = (Mode) load_param_int (ConfigParam.MODE,    Mode.BACKUP);
		guimode = (GUIMode) load_param_int (ConfigParam.GUIMODE, GUIMode.EASY);
		redist  = load_param_bool(ConfigParam.REDIST, false);
	}

	public string load_param(ConfigParam param, string default_value){

		var app_config_path = path_combine(get_user_home(), ".config/aptcarry");

		var param_file = path_combine(app_config_path, param.to_string().replace("CONFIG_PARAM_",""));
		
		if (file_exists(param_file)){
			return file_read(param_file);
		}
		else{
			return default_value;
		}
	}

	public bool load_param_bool(ConfigParam param, bool default_value){

		string txt = load_param(param, default_value.to_string());

		return bool.parse(txt);
	}

	public int load_param_int(ConfigParam param, int default_value){

		string txt = load_param(param, default_value.to_string());

		return int.parse(txt);
	}
}

public enum ConfigParam {
	BASEPATH,
	INC_REPOS,
	INC_CACHE,
	INC_PACKAGES,
	INC_USERS,
	INC_GROUPS,
	INC_HOME,
	INC_MOUNTS,
	INC_ICONS,
	INC_THEMES,
	INC_FONTS,
	INC_DCONF,
	INC_CRON,
	INC_FILES,
	INC_SCRIPTS,
	EXC_PKG_ICONS,
	EXC_PKG_THEMES,
	EXC_PKG_FONTS,
	EXC_PKG_FOREIGN,
	EXC_HOME_ENC,
	EXC_HOME_HIDDEN,
	MODE,
	GUIMODE,
	REDIST,
	MESSAGE_SHOWN,
	UI_THEME,
	WINDOW_WIDTH,
	WINDOW_HEIGHT,
	WINDOW_X,
	WINDOW_Y,
	UI_HISTORY
}


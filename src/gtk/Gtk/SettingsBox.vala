/*
 * SettingsWindow.vala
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

public class SettingsBox : Gtk.Box {

	private Gtk.Box vbox_main;
	private Gtk.ScrolledWindow options_scroll;
	private Gtk.Box actions_footer;

	protected Button btn_restore;
	protected Button btn_backup;

	private MainWindow window;
	private Gtk.Entry selected_users;
	private Gtk.Entry custom_path;
	private Gtk.Box custom_path_controls;
	private Gtk.CheckButton chk_files;
	private bool updating_files = false;
	private bool backup_custom_selected = false;
	private Gtk.CheckButton compress_xz;
	private Gtk.ComboBoxText profiles;
	private bool applying_profile = false;
	
	// init -------------------------
	
	public SettingsBox(MainWindow parent) {

		window = parent;
		
		init_ui();
	}

	public void init_ui() {
	
		orientation = Orientation.VERTICAL;
		hexpand = true;
		vexpand = true;
		vbox_main = new Gtk.Box (Orientation.VERTICAL, 6);
		vbox_main.margin = 12;
		pack_start(vbox_main, true, true, 0);

		var hbox = new Gtk.Box(Orientation.HORIZONTAL, 6);
		hbox.hexpand = true;
		options_scroll = new Gtk.ScrolledWindow(null, null);
		options_scroll.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.AUTOMATIC);
		options_scroll.hexpand = true;
		options_scroll.vexpand = true;
		options_scroll.add(hbox);
		// Only the options viewport receives surplus vertical space.
		// The review footer is always outside the scrolling area.
		vbox_main.pack_start(options_scroll, true, true, 0);

		init_options(hbox);

		init_actions();
		
		show_all();
	}

	private void init_options(Gtk.Box box) {

		var vbox = new Gtk.Box(Orientation.VERTICAL, 6);
		vbox.valign = Align.START;
		box.pack_start(vbox, true, true, 0);
		
		var label = new Gtk.Label(format_text(_("Backup/Restore Items"), true, false, true));
		label.set_use_markup(true);
		label.halign = Align.START;
		//label.margin = 12;
		vbox.add(label);

		var vbox2 = new Gtk.Box(Orientation.VERTICAL, 6);
		vbox2.margin = 6;
		vbox.add(vbox2);

		add_options_for_items(vbox2);

		// ---------------------
		
		var separator = new Gtk.Separator(Gtk.Orientation.VERTICAL);
		separator.margin = 8;
		box.pack_start(separator, false, false, 0);

		// ---------------------

		var vbox3 = new Gtk.Box(Orientation.VERTICAL, 6);
		vbox3.valign = Align.START;
		box.pack_start(vbox3, true, true, 0);

		label = new Gtk.Label(format_text(_("Settings"), true, false, true));
		label.set_use_markup(true);
		label.halign = Align.START;
		label.margin_bottom = 6;
		vbox3.add(label);

		//var vbox4 = new Gtk.Box(Orientation.VERTICAL, 6);
		//vbox4.margin = 12;
		//vbox3.add(vbox4);

		if (App.distro.has_package_backend()){ add_options_packages(vbox3); }

		add_options_home(vbox3);
		var users_label = new Gtk.Label(_("Selected users"));
		users_label.xalign = 0;
		vbox3.pack_start(users_label, false, false, 0);
		selected_users = new Gtk.Entry();
		users_label.mnemonic_widget = selected_users;
		selected_users.get_accessible().set_name(_("Selected users"));
		selected_users.placeholder_text = _("All users (or comma-separated names)");
		selected_users.set_tooltip_text(_("Limit home and user migration to the specified login names"));
		vbox3.pack_start(selected_users, false, false, 0);
		compress_xz = new Gtk.CheckButton.with_label(_("Use XZ compression for backup"));
		compress_xz.sensitive = cmd_exists("xz");
		vbox3.pack_start(compress_xz, false, false, 0);

		custom_path_controls = new Gtk.Box(Orientation.VERTICAL, 6);
		custom_path_controls.no_show_all = true;
		var custom_label = new Gtk.Label(_("Optional custom backup path"));
		custom_label.xalign = 0;
		custom_path_controls.pack_start(custom_label, false, false, 0);
		custom_path = new Gtk.Entry();
		custom_path.placeholder_text = _("One absolute file or folder path");
		custom_path.get_accessible().set_name(_("Custom backup path"));
		custom_path_controls.pack_start(custom_path, false, false, 0);
		var browse = new Gtk.Box(Orientation.HORIZONTAL, 6);
		var file_button = new Gtk.Button.with_label(_("File"));
		file_button.clicked.connect(()=>{ choose_custom_path(false); });
		browse.pack_start(file_button, false, false, 0);
		var folder_button = new Gtk.Button.with_label(_("Folder"));
		folder_button.clicked.connect(()=>{ choose_custom_path(true); });
		browse.pack_start(folder_button, false, false, 0);
		var clear = new Gtk.Button.with_label(_("Clear"));
		clear.clicked.connect(()=>{ custom_path.text = ""; });
		browse.pack_start(clear, false, false, 0);
		custom_path_controls.pack_start(browse, false, false, 0);
		vbox3.pack_start(custom_path_controls, false, false, 0);
		custom_path.changed.connect(()=>{
			if (App.mode != Mode.BACKUP){ return; }
			chk_files.sensitive = App.category_available("files") && custom_path.text.strip().length > 0;
			updating_files = true;
			chk_files.active = chk_files.sensitive;
			updating_files = false;
			backup_custom_selected = chk_files.active;
			profiles.active_id = "custom";
		});
		window.guimode_changed.connect(sync_custom_controls);
		sync_custom_controls();
	}

	private void choose_custom_path(bool folder){
		var chooser = new Gtk.FileChooserNative(_("Choose custom backup path"), window,
			folder ? Gtk.FileChooserAction.SELECT_FOLDER : Gtk.FileChooserAction.OPEN, _("Select"), _("Cancel"));
		if (chooser.run() == Gtk.ResponseType.ACCEPT){
			string? filename = chooser.get_filename();
			if (filename != null){ custom_path.text = filename; }
		}
		chooser.destroy();
	}

	private void sync_custom_controls(){
		if (custom_path_controls == null){ return; }
		if (App.mode == Mode.BACKUP && App.category_available("files")){
			custom_path_controls.no_show_all = false;
			custom_path_controls.show_all();
			custom_path_controls.no_show_all = true;
		} else { custom_path_controls.hide(); }
		compress_xz.sensitive = App.mode == Mode.BACKUP && cmd_exists("xz");
	}

	private void add_options_for_items(Gtk.Box vbox){

		string fmt = "%s - <span size=\"small\" style=\"italic\">%s</span>";

		profiles = new Gtk.ComboBoxText();
		profiles.append("custom", _("Custom selection"));
		profiles.append("personal", _("Personal data / home"));
		profiles.append("desktop", _("Desktop migration"));
		profiles.append("software", _("Software migration"));
		profiles.append("complete", _("Complete migration"));
		profiles.active_id = "custom";
		vbox.pack_start(profiles, false, false, 0);
		var profile_hint = new Gtk.Label(_("1. Choose a profile   2. Adjust categories   3. Review and run"));
		profile_hint.wrap = true;
		profile_hint.xalign = 0;
		vbox.pack_start(profile_hint, false, false, 0);

		//NOTE: connect to 'clicked' event instead of 'toggled'

		var chk_repo = create_checkbutton(vbox, fmt.printf(_("Repos"), Messages.TASK_REPOS));

		chk_repo.active = App.include_repos && App.category_available("repos");
		chk_repo.sensitive = App.category_available("repos");
		if (!chk_repo.sensitive){ chk_repo.set_tooltip_text(App.unavailable_reason("repos")); }
		chk_repo.clicked.connect(()=>{
			App.include_repos = chk_repo.active;
		});

		// ----------------------------
		
		var chk_cache = create_checkbutton(vbox, fmt.printf(_("Cache"), Messages.TASK_CACHE));

		chk_cache.active = App.include_cache && App.category_available("cache");
		chk_cache.sensitive = App.category_available("cache");
		if (!chk_cache.sensitive){ chk_cache.set_tooltip_text(App.unavailable_reason("cache")); }
		chk_cache.clicked.connect(()=>{
			App.include_cache = chk_cache.active;
		});

		// ----------------------------
		
		var chk_packages = create_checkbutton(vbox, fmt.printf(_("Packages"), Messages.TASK_PACKAGES));

		chk_packages.active = App.include_packages && App.category_available("packages");
		chk_packages.sensitive = App.category_available("packages");
		if (!chk_packages.sensitive){ chk_packages.set_tooltip_text(App.unavailable_reason("packages")); }
		chk_packages.clicked.connect(()=>{
			App.include_packages = chk_packages.active;
		});

		var btn_data_only = new Gtk.Button.with_label(_("Exclude package migration"));
		vbox.add(btn_data_only);
		btn_data_only.clicked.connect(()=>{
			chk_repo.active = false;
			chk_cache.active = false;
			chk_packages.active = false;
			App.include_repos = false;
			App.include_cache = false;
			App.include_packages = false;
			App.include_scripts = false;
		});

		// ----------------------------
		
		var chk_users = create_checkbutton(vbox, fmt.printf(_("Users"), Messages.TASK_USERS));
	
		chk_users.active = App.include_users && App.category_available("users");
		chk_users.sensitive = App.category_available("users");
		if (!chk_users.sensitive){ chk_users.set_tooltip_text(App.unavailable_reason("users")); }
		chk_users.clicked.connect(()=>{
			App.include_users = chk_users.active;
		});

		// ----------------------------

		var chk_groups = create_checkbutton(vbox, fmt.printf(_("Groups"), Messages.TASK_GROUPS));

		chk_groups.active = App.include_groups && App.category_available("groups");
		chk_groups.sensitive = App.category_available("groups");
		if (!chk_groups.sensitive){ chk_groups.set_tooltip_text(App.unavailable_reason("groups")); }
		chk_groups.clicked.connect(()=>{
			App.include_groups = chk_groups.active;
		});

		// ----------------------------

		var chk_home = create_checkbutton(vbox, fmt.printf(_("Home"), Messages.TASK_HOME));

		chk_home.active = App.include_home && App.category_available("home");
		chk_home.sensitive = App.category_available("home");
		if (!chk_home.sensitive){ chk_home.set_tooltip_text(App.unavailable_reason("home")); }
		chk_home.clicked.connect(()=>{
			App.include_home = chk_home.active;
		});

		// ----------------------------

		var chk_mounts = create_checkbutton(vbox, fmt.printf(_("Mounts"), Messages.TASK_MOUNTS));

		chk_mounts.active = App.include_mounts && App.category_available("mounts");
		chk_mounts.sensitive = App.category_available("mounts");
		if (!chk_mounts.sensitive){ chk_mounts.set_tooltip_text(App.unavailable_reason("mounts")); }
		chk_mounts.clicked.connect(()=>{
			App.include_mounts = chk_mounts.active;
		});

		// ----------------------------

		var chk_dconf = create_checkbutton(vbox, fmt.printf(_("Dconf"), Messages.TASK_DCONF));

		chk_dconf.active = App.include_dconf && App.category_available("dconf");
		chk_dconf.sensitive = App.category_available("dconf");
		if (!chk_dconf.sensitive){ chk_dconf.set_tooltip_text(App.unavailable_reason("dconf")); }
		chk_dconf.clicked.connect(()=>{
			App.include_dconf = chk_dconf.active;
		});

		// ----------------------------

		var chk_cron = create_checkbutton(vbox, fmt.printf(_("Cron"), Messages.TASK_CRON));

		chk_cron.active = App.include_cron && App.category_available("cron");
		chk_cron.sensitive = App.category_available("cron");
		if (!chk_cron.sensitive){ chk_cron.set_tooltip_text(App.unavailable_reason("cron")); }
		chk_cron.clicked.connect(()=>{
			App.include_cron = chk_cron.active;
		});

		// ----------------------------

		var chk_icons = create_checkbutton(vbox, fmt.printf(_("Icons"), Messages.TASK_ICONS));

		chk_icons.active = App.include_icons && App.category_available("icons");
		chk_icons.sensitive = App.category_available("icons");
		if (!chk_icons.sensitive){ chk_icons.set_tooltip_text(App.unavailable_reason("icons")); }
		chk_icons.clicked.connect(()=>{
			App.include_icons = chk_icons.active;
		});

		// ----------------------------

		var chk_themes = create_checkbutton(vbox, fmt.printf(_("Themes"), Messages.TASK_THEMES));

		chk_themes.active = App.include_themes && App.category_available("themes");
		chk_themes.sensitive = App.category_available("themes");
		if (!chk_themes.sensitive){ chk_themes.set_tooltip_text(App.unavailable_reason("themes")); }
		chk_themes.clicked.connect(()=>{
			App.include_themes = chk_themes.active;
		});

		// ----------------------------

		var chk_fonts = create_checkbutton(vbox, fmt.printf(_("Fonts"), Messages.TASK_FONTS));

		chk_fonts.active = App.include_fonts && App.category_available("fonts");
		chk_fonts.sensitive = App.category_available("fonts");
		if (!chk_fonts.sensitive){ chk_fonts.set_tooltip_text(App.unavailable_reason("fonts")); }
		chk_fonts.clicked.connect(()=>{
			App.include_fonts = chk_fonts.active;
		});

		// ----------------------------

		chk_files = create_checkbutton(vbox, fmt.printf(_("Files"), Messages.TASK_FILES));

		chk_files.active = App.include_files && App.category_available("files");
		chk_files.sensitive = App.category_available("files");
		if (!chk_files.sensitive){ chk_files.set_tooltip_text(App.unavailable_reason("files")); }
		chk_files.clicked.connect(()=>{
			if (updating_files){ return; }
			if (App.mode == Mode.RESTORE){ App.include_files = chk_files.active; }
			else { backup_custom_selected = chk_files.active; }
		});

		// ----------------------------

		var chk_scripts = create_checkbutton(vbox, fmt.printf(_("Scripts"), Messages.TASK_SCRIPTS));

		chk_scripts.active = App.include_scripts;
		chk_scripts.clicked.connect(()=>{
			App.include_scripts = chk_scripts.active;
		});
		btn_data_only.clicked.connect(()=>{ chk_scripts.active = false; profiles.active_id = "custom"; });
		profiles.changed.connect(()=>{
			string? profile = profiles.active_id;
			if (profile == null || profile == "custom" || applying_profile){ return; }
			applying_profile = true;
			bool all = profile == "complete";
			bool software = profile == "software";
			bool desktop = profile == "desktop";
			chk_repo.active = chk_repo.sensitive && (all || software);
			App.include_repos = chk_repo.active;
			chk_cache.active = chk_cache.sensitive && (all || software);
			App.include_cache = chk_cache.active;
			chk_packages.active = chk_packages.sensitive && (all || software);
			App.include_packages = chk_packages.active;
			chk_users.active = chk_users.sensitive && all;
			App.include_users = chk_users.active;
			chk_groups.active = chk_groups.sensitive && all;
			App.include_groups = chk_groups.active;
			chk_home.active = chk_home.sensitive && (all || desktop || profile == "personal");
			App.include_home = chk_home.active;
			chk_mounts.active = chk_mounts.sensitive && all;
			App.include_mounts = chk_mounts.active;
			chk_dconf.active = chk_dconf.sensitive && (all || desktop);
			App.include_dconf = chk_dconf.active;
			chk_cron.active = chk_cron.sensitive && all;
			App.include_cron = chk_cron.active;
			chk_icons.active = chk_icons.sensitive && (all || desktop);
			App.include_icons = chk_icons.active;
			chk_themes.active = chk_themes.sensitive && (all || desktop);
			App.include_themes = chk_themes.active;
			chk_fonts.active = chk_fonts.sensitive && (all || desktop);
			App.include_fonts = chk_fonts.active;
			updating_files = true;
			chk_files.active = chk_files.sensitive && all;
			updating_files = false;
			if (App.mode == Mode.RESTORE){ App.include_files = chk_files.active; }
			else { backup_custom_selected = chk_files.active; }
			chk_scripts.active = chk_scripts.sensitive && false;
			App.include_scripts = chk_scripts.active;
			applying_profile = false;
		});
		chk_repo.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_cache.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_packages.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_users.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_groups.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_home.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_mounts.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_dconf.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_cron.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_icons.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_themes.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_fonts.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });
		chk_files.clicked.connect(()=>{ if (!updating_files && !applying_profile){ profiles.active_id = "custom"; } });
		chk_scripts.clicked.connect(()=>{ if (!applying_profile){ profiles.active_id = "custom"; } });


		// ----------------------------

		window.guimode_changed.connect(()=>{
			App.apply_host_capabilities();
			chk_repo.sensitive = App.category_available("repos");
			chk_repo.active = chk_repo.sensitive && App.include_repos;
			chk_packages.sensitive = App.category_available("packages");
			chk_packages.active = chk_packages.sensitive && App.include_packages;
			chk_cache.sensitive = !App.redist && App.category_available("cache");
			chk_users.sensitive = !App.redist && App.category_available("users");
			chk_groups.sensitive = !App.redist && App.category_available("groups");
			chk_files.sensitive = App.category_available("files") && (App.mode == Mode.RESTORE || (custom_path != null && custom_path.text.strip().length > 0));
			chk_scripts.sensitive = App.mode == Mode.RESTORE;
			// Keep selections when switching modes; never enable scripts automatically.
			chk_cache.active = chk_cache.sensitive && App.include_cache;
			chk_users.active = chk_users.sensitive && App.include_users;
			chk_groups.active = chk_groups.sensitive && App.include_groups;
			updating_files = true;
			chk_files.active = chk_files.sensitive && (App.mode == Mode.RESTORE ? App.include_files : backup_custom_selected);
			updating_files = false;
			chk_scripts.active = chk_scripts.sensitive && App.include_scripts;
		});
	}


	// Guard the shared layout against a competing expanding spacer.
	private bool smoke_test_layout(){
		bool expand, fill;
		uint padding;
		Gtk.PackType pack_type;
		vbox_main.query_child_packing(options_scroll, out expand, out fill, out padding, out pack_type);
		bool ok = expand && fill && pack_type == Gtk.PackType.START &&
			options_scroll.vexpand && options_scroll.hexpand;
		vbox_main.query_child_packing(actions_footer, out expand, out fill, out padding, out pack_type);
		ok = ok && !expand && !actions_footer.vexpand && pack_type == Gtk.PackType.END &&
			vbox_main.get_children().length() == 2;
		query_child_packing(vbox_main, out expand, out fill, out padding, out pack_type);
		ok = ok && expand && fill && orientation == Orientation.VERTICAL;
		Gtk.PolicyType horizontal, vertical;
		options_scroll.get_policy(out horizontal, out vertical);
		ok = ok && horizontal == Gtk.PolicyType.AUTOMATIC && vertical == Gtk.PolicyType.AUTOMATIC;
		stdout.printf("GUI shared backup/restore layout smoke: %s\n", ok ? "OK" : "FAILED");
		return ok;
	}

	// Called only by the existing display smoke-test mode.
	public bool smoke_test_profiles(){
		profiles.active_id = "personal";
		bool personal = profiles.active_id == "personal" && !App.include_packages && !App.include_repos && !App.include_cache &&
			!App.include_scripts && !App.include_mounts && !App.include_users &&
			App.include_home == App.category_available("home");
		profiles.active_id = "software";
		bool software = profiles.active_id == "software" && !App.include_home && !App.include_scripts &&
			App.include_packages == App.category_available("packages") &&
			App.include_repos == App.category_available("repos");
		profiles.active_id = "desktop";
		bool desktop = profiles.active_id == "desktop" && !App.include_packages && !App.include_scripts && App.include_home == App.category_available("home") && App.include_fonts == App.category_available("fonts");
		profiles.active_id = "complete";
		bool complete = profiles.active_id == "complete" && !App.include_scripts && (!App.include_cache || App.category_available("cache"));
		profiles.active_id = "custom";
		bool custom = true;
		if (App.mode == Mode.BACKUP && App.category_available("files")){
			bool restore_selection = App.include_files;
			custom_path.text = "/tmp/aptcarry smoke 'file";
			custom = get_cmd_options().contains(" --add " + Shell.quote(custom_path.text)) && App.include_files == restore_selection;
			custom_path.text = "";
			custom = custom && get_cmd_options().contains(" --skip-files") && App.include_files == restore_selection;
		}
		return smoke_test_layout() && personal && software && desktop && complete && custom;
	}

	private void add_options_packages(Gtk.Box vbox){

		var label = new Gtk.Label("<b>%s</b>".printf(Messages.TASK_PACKAGES));
		label.set_use_markup(true);
		label.halign = Align.START;
		//label.margin = 12;
		vbox.add(label);

		var vbox2 = new Gtk.Box(Orientation.VERTICAL, 6);
		vbox2.margin = 6;
		vbox.add(vbox2);

		add_option_include_pkg_foreign(vbox2);
		
		add_option_exclude_pkg_themes(vbox2);

		add_option_exclude_pkg_icons(vbox2);

		add_option_exclude_pkg_fonts(vbox2);
	}

	private void add_option_exclude_pkg_themes(Gtk.Box vbox){

		var chk = create_checkbutton(vbox, _("Exclude theme packages"));

		chk.set_tooltip_text(_("Exclude theme packages while re-installing software.\nYou can exclude these if you are restoring themes using AptCarry.\nKeep this unchecked if you want updates."));

		chk.active = App.exclude_pkg_themes;
		chk.toggled.connect(()=>{
			App.exclude_pkg_themes = chk.active;
		});
	}

	private void add_option_exclude_pkg_icons(Gtk.Box vbox){

		var chk = create_checkbutton(vbox, _("Exclude icon packages"));

		chk.set_tooltip_text(_("Exclude icon packages while re-installing software.\nYou can exclude these if you are restoring icons using AptCarry.\nKeep this unchecked if you want updates."));

		chk.active = App.exclude_pkg_icons;
		chk.toggled.connect(()=>{
			App.exclude_pkg_icons = chk.active;
		});
	}

	private void add_option_exclude_pkg_fonts(Gtk.Box vbox){

		var chk = create_checkbutton(vbox, _("Exclude font packages"));

		chk.set_tooltip_text(_("Exclude font packages while re-installing software.\nYou can exclude these if you are restoring fonts using AptCarry.\nKeep this unchecked if you want updates."));
		
		chk.active = App.exclude_pkg_fonts;
		chk.toggled.connect(()=>{
			App.exclude_pkg_fonts = chk.active;
		});
	}

	private void add_option_include_pkg_foreign(Gtk.Box vbox){

		var chk = create_checkbutton(vbox, _("Include non-native packages"));

		chk.set_tooltip_text(_("Include packages with foreign architecture\nFor example, 32-bit (i386) packages on a 64-bit (amd64) system\nIncluding these packages can cause problems during restore."));

		chk.active = App.include_pkg_foreign;
		chk.toggled.connect(()=>{
			App.include_pkg_foreign = chk.active;
		});
	}


	private void add_options_home(Gtk.Box vbox){

		var label = new Gtk.Label("<b>%s</b>".printf(Messages.TASK_HOME));
		label.set_use_markup(true);
		label.halign = Align.START;
		//label.margin = 12;
		vbox.add(label);

		var vbox2 = new Gtk.Box(Orientation.VERTICAL, 6);
		vbox2.margin = 6;
		vbox.add(vbox2);

		add_option_exclude_home_encrypted(vbox2);
		
		add_option_exclude_home_hidden(vbox2);
	}

	private void add_option_exclude_home_encrypted(Gtk.Box vbox){

		var chk = create_checkbutton(vbox, _("Exclude encrypted home"));

		chk.set_tooltip_text(_("Exclude home directories which are encrypted"));

		chk.active = App.exclude_home_encrypted;
		chk.toggled.connect(()=>{
			App.exclude_home_encrypted = chk.active;
		});

		chk.sensitive = false;
	}
	
	private void add_option_exclude_home_hidden(Gtk.Box vbox){

		var chk = create_checkbutton(vbox, _("Exclude hidden files"));

		chk.set_tooltip_text(_("Exclude hidden files and directories in home, which contain application configuration files."));

		chk.active = App.exclude_home_hidden;
		chk.toggled.connect(()=>{
			App.exclude_home_hidden = chk.active;
		});
	}
		
	private Gtk.CheckButton create_checkbutton(Gtk.Box box, string text){

		var chk = new Gtk.CheckButton();
		box.add(chk);

		var label = new Gtk.Label(text);
		label.set_use_markup(true);
		chk.add(label);
		
		return chk;
	}
	
	private void init_actions() {

		actions_footer = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6);
		actions_footer.vexpand = false;
		vbox_main.pack_end(actions_footer, false, false, 0);

		var bbox = new Gtk.ButtonBox(Gtk.Orientation.HORIZONTAL);
		bbox.set_layout(Gtk.ButtonBoxStyle.CENTER);
		bbox.set_homogeneous(false);
		bbox.hexpand = true;
		actions_footer.add(bbox);

		//btn_backup
		btn_backup = new Gtk.Button.with_label(_("Review Backup"));
		btn_backup.get_style_context().add_class("suggested-action");
		btn_backup.no_show_all = true;
		btn_backup.set_size_request(150,-1);
		bbox.add(btn_backup);

		btn_backup.clicked.connect(btn_backup_clicked);

		//btn_restore
		btn_restore = new Gtk.Button.with_label(_("Review Restore"));
		btn_restore.get_style_context().add_class("suggested-action");
		btn_restore.no_show_all = true;
		btn_restore.set_size_request(150,-1);
		bbox.add(btn_restore);

		btn_restore.clicked.connect(btn_restore_clicked);
	}

	public void init_ui_mode() {

		Timeout.add(100, init_ui_mode_delayed);
	}
	
	private bool init_ui_mode_delayed() {

		log_debug("SettingsBox.init_ui_mode_delayed()");

		switch (App.mode){
		case Mode.BACKUP:
			gtk_show(btn_backup);
			gtk_hide(btn_restore);
			break;
			
		case Mode.RESTORE:
			gtk_hide(btn_backup);
			gtk_show(btn_restore);
			break;
		}

		return false;
	}
	
	// events

	private void btn_backup_clicked() {

		log_debug("SettingsBox.btn_backup_clicked()");
		App.apply_host_capabilities();
		if (!window.check_backup_folder()){ return; }
		
		// check if no action required ------------------------------
		
		bool none_selected = !App.include_repos && !App.include_cache && !App.include_packages
			&& !App.include_users && !App.include_groups && !App.include_home && !App.include_dconf && !App.include_cron
			&& !App.include_mounts && !App.include_icons && !App.include_themes && !App.include_fonts && !custom_backup_requested();

		if (none_selected) {
			string title = _("No Items Selected");
			string msg = _("Select items to backup");
			gtk_messagebox(title, msg, window, false);
			return;
		}

		if (!review_selection(false)){ return; }

		// save backup ---------------------

		Timeout.add(100, ()=>{

			string cmd = "pkexec aptcarry --backup-all";

			string basepath = App.basepath;

			if (App.redist){
				basepath = path_combine(App.basepath, "installer");
				cmd += " --redist";
			}

			cmd += " --basepath '%s'".printf(escape_single_quote(basepath));

			cmd += get_cmd_options();

			window.execute(cmd, true, false, false);
			
			return false;
		});
	}

	private bool custom_backup_requested(){
		return App.category_available("files") && backup_custom_selected && custom_path.text.strip().length > 0;
	}

	private Gee.ArrayList<string> selected_categories(bool restoring){
		var selected = new Gee.ArrayList<string>();
		if (App.include_repos){ selected.add(_("Repositories")); }
		if (App.include_cache && !App.redist){ selected.add(_("Package cache")); }
		if (App.include_packages){ selected.add(_("Packages")); }
		if (App.include_users && !App.redist){ selected.add(_("Users")); }
		if (App.include_groups && !App.redist){ selected.add(_("Groups")); }
		if (App.include_home){ selected.add(_("Home files")); }
		if (App.include_mounts){ selected.add(_("Mount entries")); }
		if (App.include_dconf){ selected.add(_("Dconf settings")); }
		if (App.include_cron){ selected.add(_("Cron jobs")); }
		if (App.include_icons){ selected.add(_("Icons")); }
		if (App.include_themes){ selected.add(_("Themes")); }
		if (App.include_fonts){ selected.add(_("Fonts")); }
		if (restoring ? App.include_files : custom_backup_requested()){ selected.add(_("Custom files")); }
		if (App.include_scripts && restoring){ selected.add(_("Scripts")); }
		return selected;
	}

	public string selected_category_summary(bool restoring){
		return _("Selected categories") + ": " + string.joinv(", ", selected_categories(restoring).to_array());
	}

	private bool review_selection(bool restoring){
		var selected = selected_categories(restoring);
		if (selected.size == 0){ return false; }
		if (!restoring && custom_backup_requested()){
			string source = custom_path.text.strip();
			var file = File.new_for_path(source);
			var destination = File.new_for_path(App.redist ? path_combine(App.basepath, "installer") : App.basepath);
			if (!Path.is_absolute(source) || !file.query_exists() || file.equal(destination) || destination.has_prefix(file) || file.has_prefix(destination)){
				gtk_messagebox(_("Invalid custom path"), _("Choose an existing absolute path outside the backup location; it must not contain the destination."), window, true);
				return false;
			}
		}
		if (!restoring){
			try{
				var info = File.new_for_path(App.basepath).query_filesystem_info("filesystem::readonly,filesystem::size,filesystem::free", null);
				if (info.get_attribute_boolean("filesystem::readonly") ||
					(info.get_attribute_uint64("filesystem::size") > 0 && info.get_attribute_uint64("filesystem::free") == 0)){
					gtk_messagebox(_("Backup location unavailable"), _("The destination is read-only or has no reported free space."), window, true);
					return false;
				}
			} catch (Error e){ /* Storage summary explicitly reports unknown capacity. */ }
		}
		string summary = restoring ? _("Review restore") : _("Review backup");
		string detail = _("Location") + ": " + App.basepath + "\n" + _("Destination host") + ": " + App.distro.dist_full_name + "\n";
		detail += window.storage_summary() + "\n\n" + _("Selected categories") + ": " + string.joinv(", ", selected.to_array()) + "\n";
		if (selected_users.text.strip().length > 0){ detail += _("Selected users") + ": " + selected_users.text.strip() + "\n"; }
		else { detail += _("Users: all applicable accounts") + "\n"; }
		if (restoring){
			detail += "\n" + window.backup_source_summary() + "\n" + _("Check package family, account IDs, desktop versions and mount entries. Restore can overwrite existing files. Keep an independent backup.");
		} else {
			if (custom_backup_requested()){ detail += _("Custom path") + ": " + custom_path.text.strip() + "\n"; }
			detail += "\n" + _("Required backup size is not estimated. Ensure sufficient space for new archives and retained generations.");
		}
		return gtk_messagebox_yes_no(summary, detail, window, true) == Gtk.ResponseType.YES;
	}

	private string get_cmd_options(){

		App.apply_host_capabilities();
		string cmd = "";

		if (!App.include_repos){ cmd += " --skip-repos"; }

		if (!App.include_cache || App.redist){ cmd += " --skip-cache"; }

		if (!App.include_packages){ cmd += " --skip-packages"; }
		if (!App.include_repos && !App.include_cache && !App.include_packages && !App.include_scripts){ cmd += " --data-only"; }

		if (!App.include_users || App.redist){ cmd += " --skip-users"; }

		if (!App.include_groups || App.redist){ cmd += " --skip-groups"; }

		if (!App.include_home){ cmd += " --skip-home"; }

		if (!App.include_mounts){ cmd += " --skip-mounts"; }

		if (!App.include_dconf){ cmd += " --skip-dconf"; }

		if (!App.include_cron){ cmd += " --skip-cron"; }

		if (!App.include_fonts){ cmd += " --skip-fonts"; }

		if (!App.include_icons){ cmd += " --skip-icons"; }

		if (!App.include_themes){ cmd += " --skip-themes"; }
		if (!App.category_available("files") || (App.mode == Mode.BACKUP ? !custom_backup_requested() : !App.include_files)){ cmd += " --skip-files"; }
		else if (App.mode == Mode.BACKUP){ cmd += " --add " + Shell.quote(custom_path.text.strip()); }

		if (App.include_packages){
			
			if (App.exclude_pkg_icons){ cmd += " --exclude-pkg-icons"; }

			if (App.exclude_pkg_themes){ cmd += " --exclude-pkg-themes"; }

			if (App.exclude_pkg_fonts){ cmd += " --exclude-pkg-fonts"; }

			if (App.include_pkg_foreign){ cmd += " --include-pkg-foreign"; }
		}

		if (App.include_home){

			if (App.exclude_home_hidden){ cmd += " --exclude-home-hidden"; }
		}

		if (selected_users.text.strip().length > 0){ cmd += " --users " + Shell.quote(selected_users.text.strip()); }
		if (App.mode == Mode.BACKUP && compress_xz.active && compress_xz.sensitive){ cmd += " --xz"; }
		return cmd;
	}

	private void btn_restore_clicked() {

		log_debug("SettingsBox.btn_restore_clicked()");
		App.apply_host_capabilities();
		if (!window.check_backup_folder()){ return; }
		
		// check if no action required ------------------------------
		
		bool none_selected = !App.include_repos && !App.include_cache && !App.include_packages
			&& !App.include_users && !App.include_groups && !App.include_home && !App.include_dconf && !App.include_cron
			&& !App.include_mounts && !App.include_icons && !App.include_themes && !App.include_fonts && !App.include_files && !App.include_scripts;
		
		if (none_selected) {
			string title = _("No Items Selected");
			string msg = _("All items already installed. No items selected for installation.");
			gtk_messagebox(title, msg, window, false);
			return;
		}

		bool internet_needed = App.include_repos || App.include_packages;

		if (internet_needed && !check_internet_connectivity()) {
			string title = _("Error");
			string msg = Messages.INTERNET_OFFLINE;
			gtk_messagebox(title, msg, window, false);
			return;
		}

		if (!review_selection(true)){ return; }
		bool allow_scripts = App.include_scripts;
		if (allow_scripts && gtk_messagebox_yes_no(_("Trust backup scripts?"), _("Only execute inspected scripts. They run with administrative privileges. Continue?"), window, true) != Gtk.ResponseType.YES){ return; }

		// restore backup ---------------------

		Timeout.add(100, ()=>{

			string cmd = "pkexec aptcarry --restore-all";
			if (allow_scripts){ cmd += " --allow-scripts"; }

			string basepath = App.basepath;

			if (App.redist){
				basepath = path_combine(App.basepath, "installer");
				cmd += " --redist";
			}

			cmd += " --basepath '%s'".printf(escape_single_quote(basepath));

			cmd += get_cmd_options();

			window.execute(cmd, true, false, false);
			
			return false;
		});
	}


}

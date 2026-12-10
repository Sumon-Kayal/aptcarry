/*
 * DonationWindow.vala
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

using TeeJee.Logging;
using TeeJee.FileSystem;
using TeeJee.JsonHelper;
using TeeJee.ProcessHelper;
using TeeJee.System;
using TeeJee.Misc;
using TeeJee.GtkHelper;

public class DonationWindow : Gtk.Window {

	private string username = "";

	private Gtk.Window parent_window;
	
	public DonationWindow(Gtk.Window _parent) {

		parent_window = _parent;
		
		set_title(_("Donate"));
		window_position = WindowPosition.CENTER_ON_PARENT;
		set_transient_for(parent_window);
		set_destroy_with_parent (true);
		set_modal (true);
		set_deletable(true);
		set_skip_taskbar_hint(false);
		set_default_size (500, 20);
		icon = get_app_icon(16);

		//vbox_main
		var vbox_main = new Gtk.Box(Orientation.VERTICAL, 6);
		vbox_main.margin = 12;
		vbox_main.spacing = 6;
		add(vbox_main);
		//vbox_main.homogeneous = false;

		//get_action_area().visible = false;

		string msg = _("Did you find this application useful? You can buy %s a coffee or donate via PayPal to support the original Aptik developer. AptCarry is an independently maintained free and open-source fork. The donation links below belong to the original developer. See the original project's Donation Features link for details.\n\nPlease use the AptCarry GitHub issue tracker to report issues and request features.");

		/*msg += "\n\nIf you make a donation to this project you will receive a plugin as a special gift. This plugin generates a stand-alone installer from the backup files. The installer can be executed on a fresh Linux installation to transform it to the original system. You can distribute this installer as a \"transformation pack\" to create your own customized distribution.\n\nThanks,\nTony George";*/
		
		var label = new Gtk.Label(null);
		label.set_markup(Markup.escape_text(msg).printf("<b>Tony George</b>"));
		label.wrap = true;
		label.wrap_mode = Pango.WrapMode.WORD;
		label.max_width_chars = 50;
		label.halign = Align.CENTER;
		label.valign = Align.CENTER;
		label.set_justify(Justification.CENTER);
		//label.yalign = 0.5f;
		label.margin_bottom = 48;

		var scrolled = new Gtk.ScrolledWindow(null, null);
		scrolled.hscrollbar_policy = PolicyType.NEVER;
		scrolled.vscrollbar_policy = PolicyType.NEVER;
		scrolled.add (label);
		vbox_main.add(scrolled);
		
		/*var hbox = new Gtk.Box(Orientation.HORIZONTAL, 6);
		hbox.margin_top = 24;
		vbox_main.pack_start(hbox, false, false, 0);
		
		var bbox = new Gtk.ButtonBox(Orientation.HORIZONTAL);
		//bbox.set_layout(Gtk.ButtonBoxStyle.EXPAND);
		bbox.set_spacing(6);
		bbox.set_homogeneous(false);
		hbox.add(bbox);
		* */

		if (get_user_id_effective() == 0){
			username = get_username();
		}

		// donation_features
		var button = new Gtk.LinkButton.with_label("", _("Donation Features"));
		button.set_tooltip_text("https://github.com/teejee2008/aptik/wiki/Donation-Features");
		vbox_main.add(button);
		button.clicked.connect(() => {
			xdg_open("https://github.com/teejee2008/aptik/wiki/Donation-Features", username);
		});
		
		// donate paypal
		button = new Gtk.LinkButton.with_label("", _("Donate with PayPal"));
		button.set_tooltip_text("Donate to: teejeetech@gmail.com");
		vbox_main.add(button);
		button.clicked.connect(() => {
		xdg_open("https://www.paypal.com/cgi-bin/webscr?business=teejeetech@gmail.com&cmd=_xclick&currency_code=USD&amount=10&item_name=Aptik%20Donation", username);
		});

		// patreon
		button = new Gtk.LinkButton.with_label("", _("Become a Patron"));
		button.set_tooltip_text("https://www.patreon.com/bePatron?u=3059450");
		vbox_main.add(button);
		button.clicked.connect(() => {
			xdg_open("https://www.patreon.com/bePatron?u=3059450", username);
		});

		// issue tracker
		button = new Gtk.LinkButton.with_label("", _("Report Issues, Request Features, Ask Questions"));
		button.set_tooltip_text("https://github.com/Sumon-Kayal/aptcarry/issues");
		vbox_main.add(button);
		button.clicked.connect(() => {
			xdg_open("https://github.com/Sumon-Kayal/aptcarry/issues", username);
		});

		// user manual
		button = new Gtk.LinkButton.with_label("", _("User Manual"));
		button.set_tooltip_text("https://github.com/Sumon-Kayal/aptcarry/blob/main/MANUAL.md");
		vbox_main.add(button);
		button.clicked.connect(() => {
			xdg_open("https://github.com/Sumon-Kayal/aptcarry/blob/main/MANUAL.md", username);
		});

		// medium
		button = new Gtk.LinkButton.with_label("", _("Follow Tony George on Medium"));
		button.set_tooltip_text("https://medium.com/@teejeetech");
		vbox_main.add(button);
		button.clicked.connect(() => {
			xdg_open("https://medium.com/@teejeetech", username);
		});

		// close window
		button = new Gtk.LinkButton.with_label("", _("Close"));
		vbox_main.add(button);
		button.clicked.connect(() => {
			this.destroy();
		});

		this.show_all();
	}
}


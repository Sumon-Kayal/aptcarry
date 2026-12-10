/*
 * SPDX-License-Identifier: GPL-2.0-or-later
 * Inherited from aptik-gtk; see upstream debian/copyright (GPL-2+).
 * Upstream copyright: Tony George and contributors, as recorded there.
 * Source: https://github.com/teejee2008/aptik-gtk/blob/master/src/Utility/Gtk/CellRendererProgress2.vala
 * Existing upstream permissions are preserved. See docs/legal/AUDIT.md.
 */
	public class CellRendererProgress2 : Gtk.CellRendererProgress{
		public override void render (Cairo.Context cr, Gtk.Widget widget, Gdk.Rectangle background_area, Gdk.Rectangle cell_area, Gtk.CellRendererState flags) {
			if (text == "--")
				return;

			int diff = (int) ((cell_area.height - height)/2);

			// Apply the new height into the bar, and center vertically:
			Gdk.Rectangle new_area = Gdk.Rectangle() ;
			new_area.x = cell_area.x;
			new_area.y = cell_area.y + diff;
			new_area.width = width - 5;
			new_area.height = height;

			base.render(cr, widget, background_area, new_area, flags);
		}
	}


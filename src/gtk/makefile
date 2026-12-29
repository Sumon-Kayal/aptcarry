SHELL=/bin/bash
CFLAGS=--std=c99
prefix=/usr
bindir=$(prefix)/bin
sharedir=$(prefix)/share
launcherdir=$(sharedir)/applications
app_name=aptcarry-gtk
app_fullname='AptCarry GTK'

# VTE >= 0.52 exposes feed_child(uint8[]).
vte_minor=$(shell pkg-config --modversion vte-2.91 2>/dev/null | cut -d. -f2)
vte_symbol=
ifeq ($(shell test -n "$(vte_minor)" && test "$(vte_minor)" -lt 52 && echo old),old)
vte_symbol=-D VTE_291_OLD
endif
symbols=$(vte_symbol)

.PHONY: all clean install uninstall test
all:
	valac -X -D'GETTEXT_PACKAGE="${app_name}"' --Xcc="-lm" ${symbols} --Xcc="-g" --Xcc="-O3" \
		*.vala Gtk/*.vala Utility/Console/*.vala Utility/Gtk/*.vala Utility/*.vala \
		-o ${app_name} \
		--pkg glib-2.0 \
		--pkg gio-unix-2.0 \
		--pkg posix \
		--pkg gee-0.8 \
		--pkg json-glib-1.0 \
		--pkg vte-2.91 \
		--pkg gtk+-3.0

test:
	python3 -m unittest discover -s ../../tests -v

clean:
	rm -f *.c *.o *.mo ${app_name}

install:
	install -D -m 0755 ${app_name} "$(DESTDIR)$(bindir)/${app_name}"
	install -d "$(DESTDIR)$(sharedir)/${app_name}"
	cp -r --no-preserve=ownership ./share/${app_name}/. "$(DESTDIR)$(sharedir)/${app_name}/"
	install -D -m 0644 ${app_name}.desktop "$(DESTDIR)$(launcherdir)/${app_name}.desktop"
	install -D -m 0644 share/pixmaps/${app_name}.svg "$(DESTDIR)$(sharedir)/pixmaps/${app_name}.svg"

uninstall:
	rm -f "$(DESTDIR)$(bindir)/${app_name}"
	rm -rf "$(DESTDIR)$(sharedir)/${app_name}"
	rm -f "$(DESTDIR)$(launcherdir)/${app_name}.desktop"
	rm -f "$(DESTDIR)$(sharedir)/pixmaps/${app_name}.svg"

SHELL=/bin/bash
CFLAGS=--std=c99
prefix=/usr
bindir=$(prefix)/bin
sharedir=$(prefix)/share
polkitdir=$(sharedir)/polkit-1/actions
app_name=aptcarry
app_fullname=AptCarry

.PHONY: all clean install uninstall test
all:
	valac -X -D'GETTEXT_PACKAGE="${app_name}"' --Xcc="-lm" --Xcc="-g" --Xcc="-Os" --Xcc="-D_DEFAULT_SOURCE" \
		*.vala Console/*.vala Utility/Console/*.vala \
		-o ${app_name} \
		--pkg glib-2.0 \
		--pkg gio-unix-2.0 \
		--pkg posix \
		--pkg gee-0.8

test:
	python3 -m unittest discover -s ../../tests -v

clean:
	rm -f *.c *.o *.mo ${app_name}

install:
	install -D -m 0755 ${app_name} "$(DESTDIR)$(bindir)/${app_name}"
	install -D -m 0755 share/aptcarry-repositories.py "$(DESTDIR)$(sharedir)/aptcarry/aptcarry-repositories.py"
	install -D -m 0755 share/aptcarry-archives.py "$(DESTDIR)$(sharedir)/aptcarry/aptcarry-archives.py"
	install -D -m 0755 share/aptcarry-gen.py "$(DESTDIR)$(bindir)/aptcarry-gen"
	install -D -m 0644 share/polkit-1/actions/org.aptcarry.pkexec.policy "$(DESTDIR)$(polkitdir)/org.aptcarry.pkexec.policy"

uninstall:
	rm -f "$(DESTDIR)$(bindir)/${app_name}"
	rm -f "$(DESTDIR)$(sharedir)/aptcarry/aptcarry-repositories.py"
	rm -f "$(DESTDIR)$(sharedir)/aptcarry/aptcarry-archives.py"
	rm -f "$(DESTDIR)$(bindir)/aptcarry-gen"
	rm -f "$(DESTDIR)$(polkitdir)/org.aptcarry.pkexec.policy"

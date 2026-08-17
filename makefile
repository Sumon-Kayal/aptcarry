all:
	cd src/console; make all
	cd src/gtk; make all

clean:
	cd src/console; make clean
	cd src/gtk; make clean

install:
	cd src/console; make install
	cd src/gtk; make install

uninstall:
	cd src/console; make uninstall
	cd src/gtk; make uninstall

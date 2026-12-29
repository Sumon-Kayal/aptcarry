.PHONY: all clean install uninstall test
all:
	bash ./scripts/build-log.sh bash -c '$(MAKE) -C src/console all && $(MAKE) -C src/gtk all'

clean:
	$(MAKE) -C src/console clean
	$(MAKE) -C src/gtk clean

install:
	$(MAKE) -C src/console install
	$(MAKE) -C src/gtk install

uninstall:
	$(MAKE) -C src/console uninstall
	$(MAKE) -C src/gtk uninstall

test:
	python3 -m unittest discover -s tests -v

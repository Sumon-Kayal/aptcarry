.PHONY: all clean install uninstall
all:
	bash ./scripts/build-log.sh bash -c '$(MAKE) -C src/console all && $(MAKE) -C src/gtk all'

clean install uninstall:
	$(MAKE) -C src/console $@
	$(MAKE) -C src/gtk $@

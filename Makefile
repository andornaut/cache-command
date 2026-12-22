# Do not turn an unset HOME into the root-relative path /.local.
PREFIX    ?= $(if $(strip $(HOME)),$(HOME)/.local,$(error HOME is not set; set PREFIX explicitly))
BINPREFIX ?= $(PREFIX)/bin
SUDO      ?=
TARGETS = cache-command

.PHONY: all install uninstall

all:
	@echo "Run make install"

install:
	$(SUDO) mkdir -p "$(DESTDIR)$(BINPREFIX)"
	$(SUDO) cp -pf $(TARGETS) "$(DESTDIR)$(BINPREFIX)/"
	for target in $(TARGETS); do $(SUDO) chmod 755 "$(DESTDIR)$(BINPREFIX)/$${target}"; done

uninstall:
	for target in $(TARGETS); do $(SUDO) rm -f "$(DESTDIR)$(BINPREFIX)/$${target}"; done

MARKDOWN_IMAGE := node:24.24.0
SHELLCHECK_IMAGE := koalaman/shellcheck:v0.12.0

export MARKDOWN_IMAGE SHELLCHECK_IMAGE

.PHONY: check

check:
	@./tests/container/check

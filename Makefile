SHELL := /bin/bash
VERSION := $(shell cat VERSION)
DIST_DIR := dist
ARCHIVE_BASE := easyconnect-docker-for-mac-v$(VERSION)

.PHONY: all test static routes install uninstall clean package

all: test

test: static routes

static:
	./tests/test_static.sh

routes:
	./tests/test_routes.sh

install:
	./install.sh

uninstall:
	./uninstall.sh

clean:
	rm -rf "$(DIST_DIR)"

package: test clean
	mkdir -p "$(DIST_DIR)/$(ARCHIVE_BASE)"
	tar --exclude='./.git' --exclude='./dist' --exclude='.git' --exclude='dist' -cf - . | tar -xf - -C "$(DIST_DIR)/$(ARCHIVE_BASE)"
	(cd "$(DIST_DIR)" && zip -qr "$(ARCHIVE_BASE).zip" "$(ARCHIVE_BASE)")
	(cd "$(DIST_DIR)" && tar -czf "$(ARCHIVE_BASE).tar.gz" "$(ARCHIVE_BASE)")
	@printf 'Created:\n  %s\n  %s\n' \
	  "$(DIST_DIR)/$(ARCHIVE_BASE).zip" \
	  "$(DIST_DIR)/$(ARCHIVE_BASE).tar.gz"

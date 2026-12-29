PREFIX ?= $(HOME)/.local
FORMAT_PATHS = Sources Package.swift
.PHONY: build test lint fmt check install install-bar uninstall
build:
	swift build
test:
	swift test
lint:
	swift format lint --strict --recursive $(FORMAT_PATHS)
fmt:
	swift format --in-place --recursive $(FORMAT_PATHS)
check: lint build test
install:
	swift build -c release
	install -d $(PREFIX)/bin
	install .build/release/xcpulse $(PREFIX)/bin/xcpulse
install-bar:
	scripts/bundle-bar.sh
	pkill -x XcpulseBar || true
	rm -rf "$(HOME)/Applications/XcpulseBar.app"
	mkdir -p "$(HOME)/Applications"
	cp -R build/XcpulseBar.app "$(HOME)/Applications/"
	open "$(HOME)/Applications/XcpulseBar.app"
uninstall:
	rm -f $(PREFIX)/bin/xcpulse

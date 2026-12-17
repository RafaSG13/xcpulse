PREFIX ?= $(HOME)/.local
FORMAT_PATHS = Sources Package.swift
.PHONY: build test lint fmt check install uninstall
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
uninstall:
	rm -f $(PREFIX)/bin/xcpulse

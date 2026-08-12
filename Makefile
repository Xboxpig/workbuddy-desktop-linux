SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c

APP_DIR := $(CURDIR)/workbuddy-ai-app
PACKAGE_NAME := workbuddy-ai
MAX_BUILD_THREADS ?= 0
DEB_GLOB := $(CURDIR)/dist/$(PACKAGE_NAME)_*.deb
RPM_GLOB := $(CURDIR)/dist/$(PACKAGE_NAME)-*.rpm
PACMAN_GLOB := $(CURDIR)/dist/$(PACKAGE_NAME)-[0-9]*.pkg.tar.*
.DEFAULT_GOAL := help

NATIVE_PKG_FORMAT_CMD = format=""; \
if [ -r /etc/os-release ]; then . /etc/os-release; fi; \
case " $${ID:-} $${ID_LIKE:-} " in \
  *" arch "*|*" manjaro "*|*" endeavouros "*) format="pacman" ;; \
  *" fedora "*|*" rhel "*|*" suse "*|*" opensuse "*) format="rpm" ;; \
  *" debian "*|*" ubuntu "*|*" linuxmint "*|*" pop "*) format="deb" ;; \
esac; \
if [ -z "$$format" ]; then \
  if command -v makepkg >/dev/null 2>&1; then format="pacman"; \
  elif command -v dpkg-deb >/dev/null 2>&1; then format="deb"; \
  elif command -v rpmbuild >/dev/null 2>&1; then format="rpm"; fi; \
fi; \
printf '%s\n' "$$format"

.PHONY: help build-app build-app-fresh run-app deb rpm pacman appimage package install clean-dist

help:
	@printf '\nWorkBuddy AI for Linux\n\n'
	@printf '  %-18s %s\n' "make build-app" "Build workbuddy-ai-app/ from DMG=/path/to/WorkBuddy.dmg"
	@printf '  %-18s %s\n' "make build-app-fresh" "Rebuild the generated app from the supplied or cached DMG"
	@printf '  %-18s %s\n' "make run-app" "Launch workbuddy-ai-app/"
	@printf '  %-18s %s\n' "make deb" "Build a Debian package"
	@printf '  %-18s %s\n' "make rpm" "Build an RPM package"
	@printf '  %-18s %s\n' "make pacman" "Build an Arch/Manjaro package"
	@printf '  %-18s %s\n' "make appimage" "Build an AppImage"
	@printf '  %-18s %s\n' "make package" "Build for the detected native package format"
	@printf '  %-18s %s\n' "make install" "Install the newest native package"
	@printf '  %-18s %s\n' "make clean-dist" "Remove generated dist/ artifacts"
	@printf '\nVariables:\n\n'
	@printf '  %-18s %s\n' "DMG=/path/file.dmg" "Authorized WorkBuddy AI macOS x64 DMG (required unless ./WorkBuddy.dmg exists)"
	@printf '  %-18s %s\n' "PACKAGE_VERSION=..." "Override the generated package version"
	@printf '  %-18s %s\n' "MAX_BUILD_THREADS=8" "Limit native build and Debian compression jobs"
	@printf '  %-18s %s\n' "APPIMAGETOOL=..." "Override the appimagetool executable"
	@printf '\nExamples:\n\n'
	@printf '  %s\n' "make build-app DMG=/path/to/WorkBuddy.dmg"
	@printf '  %s\n' "make run-app"
	@printf '  %s\n' "make pacman PACKAGE_VERSION=5.3.11.1"
	@printf '  %s\n\n' "make package && make install"

build-app:
	@echo "[make] Regenerating workbuddy-ai-app from WorkBuddy DMG"
	MAX_BUILD_THREADS="$(MAX_BUILD_THREADS)" ./install.sh $(if $(strip $(DMG)),"$(DMG)")

build-app-fresh:
	@echo "[make] Rebuilding workbuddy-ai-app from WorkBuddy DMG"
	MAX_BUILD_THREADS="$(MAX_BUILD_THREADS)" ./install.sh --fresh $(if $(strip $(DMG)),"$(DMG)")

run-app:
	@[ -x "$(APP_DIR)/start.sh" ] || { echo "[make] Missing launcher: $(APP_DIR)/start.sh. Run make build-app first." >&2; exit 1; }
	"$(APP_DIR)/start.sh"

deb:
	MAX_BUILD_THREADS="$(MAX_BUILD_THREADS)" PACKAGE_VERSION="$(or $(PACKAGE_VERSION),)" ./scripts/build-deb.sh

rpm:
	PACKAGE_VERSION="$(or $(PACKAGE_VERSION),)" ./scripts/build-rpm.sh

pacman:
	PACKAGE_VERSION="$(or $(PACKAGE_VERSION),)" ./scripts/build-pacman.sh

appimage:
	PACKAGE_VERSION="$(or $(PACKAGE_VERSION),)" ./scripts/build-appimage.sh

package:
	@format="$$( $(NATIVE_PKG_FORMAT_CMD) )"; \
	case "$$format" in \
	  pacman) $(MAKE) pacman ;; \
	  deb) $(MAKE) deb ;; \
	  rpm) $(MAKE) rpm ;; \
	  *) echo "[make] No supported package builder is installed." >&2; exit 1 ;; \
	esac

install:
	@format="$$( $(NATIVE_PKG_FORMAT_CMD) )"; \
	latest_file() { find "$(CURDIR)/dist" -maxdepth 1 -type f -name "$$1" -printf '%f\n' 2>/dev/null | sort -V | tail -n 1; }; \
	case "$$format" in \
	  pacman) pkg="$$(latest_file '$(PACKAGE_NAME)-*.pkg.tar.*')"; [ -n "$$pkg" ] || { echo "[make] No pacman package found." >&2; exit 1; }; sudo pacman -U --needed "$(CURDIR)/dist/$$pkg" ;; \
	  deb) pkg="$$(latest_file '$(PACKAGE_NAME)_*.deb')"; [ -n "$$pkg" ] || { echo "[make] No Debian package found." >&2; exit 1; }; sudo dpkg -i "$(CURDIR)/dist/$$pkg" ;; \
	  rpm) pkg="$$(latest_file '$(PACKAGE_NAME)-*.rpm')"; [ -n "$$pkg" ] || { echo "[make] No RPM package found." >&2; exit 1; }; sudo rpm -Uvh "$(CURDIR)/dist/$$pkg" ;; \
	  *) echo "[make] No supported package manager found." >&2; exit 1 ;; \
	esac

clean-dist:
	rm -rf "$(CURDIR)/dist"

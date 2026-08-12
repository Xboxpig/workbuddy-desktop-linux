#!/bin/bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
. "$REPO_DIR/scripts/lib/workbuddy-package-common.sh"

APP_DIR="${APP_DIR_OVERRIDE:-$REPO_DIR/workbuddy-ai-app}"
DIST_DIR="${DIST_DIR_OVERRIDE:-$REPO_DIR/dist}"
PKGBUILD_TEMPLATE="$REPO_DIR/packaging/linux/PKGBUILD.template"
DESKTOP_TEMPLATE="$REPO_DIR/packaging/linux/workbuddy-ai.desktop"

PACKAGE_NAME="${PACKAGE_NAME:-workbuddy-ai}"
PACKAGE_DISPLAY_NAME="${PACKAGE_DISPLAY_NAME:-WorkBuddy AI}"
PACKAGE_COMMENT="${PACKAGE_COMMENT:-Run WorkBuddy AI on Linux}"
PACKAGE_WITH_UPDATER="${PACKAGE_WITH_UPDATER:-0}"
PACKAGE_VERSION="${PACKAGE_VERSION:-$(date -u +%Y.%m.%d.%H%M%S)}"
ICON_SOURCE="$(workbuddy_resolve_icon)"
MAX_BUILD_THREADS="${MAX_BUILD_THREADS:-0}"

map_arch() {
    case "$(uname -m)" in
        x86_64|aarch64) uname -m ;;
        *) workbuddy_error "Unsupported architecture: $(uname -m)" ;;
    esac
}

main() {
    workbuddy_require_no_wrapper_updater
    workbuddy_ensure_app_layout
    workbuddy_ensure_file "$PKGBUILD_TEMPLATE" "PKGBUILD template"
    workbuddy_ensure_file "$DESKTOP_TEMPLATE" "desktop template"
    workbuddy_ensure_file "$ICON_SOURCE" "icon"
    command -v makepkg >/dev/null 2>&1 || workbuddy_error "makepkg is required (part of pacman)"
    [ "$(id -u)" -ne 0 ] || workbuddy_error "makepkg cannot run as root. Run this script as a regular user."

    local build_root
    build_root="$(mktemp -d)"
    trap "rm -rf '$build_root'" EXIT
    local staging_root="$build_root/staging"
    workbuddy_stage_common_package_files "$staging_root"
    workbuddy_normalize_permissions "$staging_root"

    local arch
    arch="$(map_arch)"
    sed \
        -e "s/__PACKAGE_NAME__/$PACKAGE_NAME/g" \
        -e "s/__PKGVER__/$PACKAGE_VERSION/g" \
        -e 's/__PKGREL__/1/g' \
        -e "s|__STAGING_DIR__|$staging_root|g" \
        -e "s/__ARCH__/$arch/g" \
        "$PKGBUILD_TEMPLATE" > "$build_root/PKGBUILD"

    mkdir -p "$DIST_DIR"
    workbuddy_info "Building $PACKAGE_NAME-$PACKAGE_VERSION-1-$arch.pkg.tar.zst"
    (cd "$build_root" && PKGDEST="$DIST_DIR" PKGEXT=.pkg.tar.zst makepkg -f --nodeps --skipinteg) >&2
    local pkg_file
    pkg_file="$(find "$DIST_DIR" -name "$PACKAGE_NAME-$PACKAGE_VERSION-*.pkg.tar.zst" -print -quit)"
    [ -f "$pkg_file" ] || workbuddy_error "makepkg did not produce a package"
    ln -sfn "$(basename "$pkg_file")" "$DIST_DIR/$PACKAGE_NAME-latest.pkg.tar.zst"
    workbuddy_info "Built package: $pkg_file"
}

main "$@"

#!/bin/bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
. "$REPO_DIR/scripts/lib/workbuddy-package-common.sh"

APP_DIR="${APP_DIR_OVERRIDE:-$REPO_DIR/workbuddy-ai-app}"
PKG_ROOT="${PKG_ROOT_OVERRIDE:-$REPO_DIR/dist/deb-root}"
DIST_DIR="${DIST_DIR_OVERRIDE:-$REPO_DIR/dist}"
CONTROL_TEMPLATE="$REPO_DIR/packaging/linux/control"
DESKTOP_TEMPLATE="$REPO_DIR/packaging/linux/workbuddy-ai.desktop"

PACKAGE_NAME="${PACKAGE_NAME:-workbuddy-ai}"
PACKAGE_DISPLAY_NAME="${PACKAGE_DISPLAY_NAME:-WorkBuddy AI}"
PACKAGE_COMMENT="${PACKAGE_COMMENT:-Run WorkBuddy AI on Linux}"
PACKAGE_WITH_UPDATER="${PACKAGE_WITH_UPDATER:-0}"
PACKAGE_VERSION="${PACKAGE_VERSION:-$(date -u +%Y.%m.%d.%H%M%S)}"
ICON_SOURCE="$(workbuddy_resolve_icon)"
MAX_BUILD_THREADS="${MAX_BUILD_THREADS:-0}"

validate_max_build_threads() {
    case "$MAX_BUILD_THREADS" in
        ""|*[!0-9]*) workbuddy_error "MAX_BUILD_THREADS must be 0 or a positive integer" ;;
    esac
}

map_arch() {
    case "$(dpkg --print-architecture)" in
        amd64|arm64|armhf) dpkg --print-architecture ;;
        *) workbuddy_error "Unsupported Debian architecture: $(dpkg --print-architecture)" ;;
    esac
}

main() {
    validate_max_build_threads
    workbuddy_require_no_wrapper_updater
    workbuddy_ensure_app_layout
    workbuddy_ensure_file "$CONTROL_TEMPLATE" "Debian control template"
    workbuddy_ensure_file "$DESKTOP_TEMPLATE" "desktop template"
    workbuddy_ensure_file "$ICON_SOURCE" "icon"
    command -v dpkg-deb >/dev/null 2>&1 || workbuddy_error "dpkg-deb is required"
    command -v dpkg >/dev/null 2>&1 || workbuddy_error "dpkg is required"

    local arch output_file
    arch="$(map_arch)"
    output_file="$DIST_DIR/${PACKAGE_NAME}_${PACKAGE_VERSION}_${arch}.deb"

    workbuddy_info "Preparing package root at $PKG_ROOT"
    rm -rf "$PKG_ROOT"
    mkdir -p "$PKG_ROOT/DEBIAN"
    workbuddy_stage_common_package_files "$PKG_ROOT"
    workbuddy_normalize_permissions "$PKG_ROOT"

    sed \
        -e "s/__PACKAGE_NAME__/$PACKAGE_NAME/g" \
        -e "s/__VERSION__/$PACKAGE_VERSION/g" \
        -e "s/__ARCH__/$arch/g" \
        "$CONTROL_TEMPLATE" > "$PKG_ROOT/DEBIAN/control"
    chmod 0644 "$PKG_ROOT/DEBIAN/control"

    mkdir -p "$DIST_DIR"
    workbuddy_info "Building $output_file"
    if [ "$MAX_BUILD_THREADS" != "0" ]; then
        DPKG_DEB_THREADS_MAX="$MAX_BUILD_THREADS" dpkg-deb --root-owner-group --build "$PKG_ROOT" "$output_file" >&2
    else
        dpkg-deb --root-owner-group --build "$PKG_ROOT" "$output_file" >&2
    fi
    workbuddy_info "Built package: $output_file"
}

main "$@"

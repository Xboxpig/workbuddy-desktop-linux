#!/bin/bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
. "$REPO_DIR/scripts/lib/workbuddy-package-common.sh"

APP_DIR="${APP_DIR_OVERRIDE:-$REPO_DIR/workbuddy-ai-app}"
DIST_DIR="${DIST_DIR_OVERRIDE:-$REPO_DIR/dist}"
APPDIR="${APPIMAGE_APPDIR_OVERRIDE:-$REPO_DIR/dist/appimage.AppDir}"
APPRUN_TEMPLATE="$REPO_DIR/packaging/appimage/AppRun"
DESKTOP_TEMPLATE="$REPO_DIR/packaging/appimage/workbuddy-ai.desktop"
PACKAGE_NAME="${PACKAGE_NAME:-workbuddy-ai}"
PACKAGE_DISPLAY_NAME="${PACKAGE_DISPLAY_NAME:-WorkBuddy AI}"
PACKAGE_COMMENT="${PACKAGE_COMMENT:-Run WorkBuddy AI on Linux}"
PACKAGE_WITH_UPDATER="${PACKAGE_WITH_UPDATER:-0}"
PACKAGE_VERSION="${PACKAGE_VERSION:-$(date -u +%Y.%m.%d.%H%M%S)}"
ICON_SOURCE="$(workbuddy_resolve_icon)"

map_arch() {
    case "$(uname -m)" in
        x86_64) printf '%s\n' x86_64 ;;
        aarch64|arm64) printf '%s\n' aarch64 ;;
        armv7l|armhf) printf '%s\n' armhf ;;
        *) workbuddy_error "Unsupported AppImage architecture: $(uname -m)" ;;
    esac
}

resolve_appimagetool() {
    if [ -n "${APPIMAGETOOL:-}" ]; then
        [ -x "$APPIMAGETOOL" ] || workbuddy_error "APPIMAGETOOL is not executable: $APPIMAGETOOL"
        printf '%s\n' "$APPIMAGETOOL"
        return
    fi
    command -v appimagetool >/dev/null 2>&1 || workbuddy_error "appimagetool is required. Install it or set APPIMAGETOOL=/path/to/appimagetool."
    command -v appimagetool
}

prepare_appdir() {
    workbuddy_info "Preparing AppDir at $APPDIR"
    rm -rf "$APPDIR"
    mkdir -p "$APPDIR/opt" "$APPDIR/usr/share/applications" "$APPDIR/usr/share/icons/hicolor/256x256/apps"
    cp -aT "$APP_DIR" "$APPDIR/opt/$PACKAGE_NAME"
    sed "s|__PACKAGE_NAME__|$PACKAGE_NAME|g" "$APPRUN_TEMPLATE" > "$APPDIR/AppRun"
    chmod 0755 "$APPDIR/AppRun"
    workbuddy_render_desktop_entry "$DESKTOP_TEMPLATE" "$APPDIR/$PACKAGE_NAME.desktop"
    cp "$APPDIR/$PACKAGE_NAME.desktop" "$APPDIR/usr/share/applications/$PACKAGE_NAME.desktop"
    cp "$ICON_SOURCE" "$APPDIR/$PACKAGE_NAME.png"
    cp "$ICON_SOURCE" "$APPDIR/.DirIcon"
    cp "$ICON_SOURCE" "$APPDIR/usr/share/icons/hicolor/256x256/apps/$PACKAGE_NAME.png"
    workbuddy_normalize_permissions "$APPDIR"
}

main() {
    workbuddy_require_no_wrapper_updater
    workbuddy_ensure_app_layout
    workbuddy_ensure_file "$APPRUN_TEMPLATE" "AppImage AppRun template"
    workbuddy_ensure_file "$DESKTOP_TEMPLATE" "AppImage desktop template"
    workbuddy_ensure_file "$ICON_SOURCE" "icon"
    local arch appimagetool output_file
    arch="$(map_arch)"
    appimagetool="$(resolve_appimagetool)"
    output_file="$DIST_DIR/$PACKAGE_NAME-$PACKAGE_VERSION-$arch.AppImage"
    prepare_appdir
    mkdir -p "$DIST_DIR"
    workbuddy_info "Building AppImage: $output_file"
    ARCH="$arch" VERSION="$PACKAGE_VERSION" "$appimagetool" --no-appstream "$APPDIR" "$output_file" >&2
    chmod 0755 "$output_file"
    workbuddy_info "Built AppImage: $output_file"
}

main "$@"

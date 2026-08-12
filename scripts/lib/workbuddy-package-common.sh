#!/bin/bash
# Shared packaging helpers for the WorkBuddy AI Linux port.
#
# Sourced by scripts/build-*.sh. Do not run directly.
# shellcheck shell=bash

workbuddy_info() {
    echo "[INFO] $*" >&2
}

workbuddy_error() {
    echo "[ERROR] $*" >&2
    exit 1
}

workbuddy_require_no_wrapper_updater() {
    case "${PACKAGE_WITH_UPDATER:-0}" in
        0|false|False|FALSE|no|No|NO|off|Off|OFF) ;;
        *) workbuddy_error "PACKAGE_WITH_UPDATER is unsupported for WorkBuddy; use the upstream application's update flow." ;;
    esac
}

workbuddy_ensure_file() {
    local path="$1"
    local description="$2"

    [ -f "$path" ] || workbuddy_error "Missing $description: $path"
}

workbuddy_ensure_app_layout() {
    [ -d "$APP_DIR" ] || workbuddy_error "Missing app directory: $APP_DIR. Run ./install.sh first."
    [ -x "$APP_DIR/start.sh" ] || workbuddy_error "Missing launcher: $APP_DIR/start.sh"
    [ -x "$APP_DIR/electron" ] || workbuddy_error "Missing Linux Electron runtime: $APP_DIR/electron"
    [ -f "$APP_DIR/resources/app.asar" ] || workbuddy_error "Missing WorkBuddy application bundle: $APP_DIR/resources/app.asar"
    [ -f "$APP_DIR/resources/app.asar.unpacked/cli/product.json" ] || \
        workbuddy_error "Missing unpacked WorkBuddy CLI product configuration; rebuild the app."
}

workbuddy_resolve_icon() {
    if [ -n "${PACKAGE_ICON_SOURCE:-}" ]; then
        printf '%s\n' "$PACKAGE_ICON_SOURCE"
        return 0
    fi
    printf '%s\n' "$APP_DIR/workbuddy-ai.png"
}

workbuddy_render_desktop_entry() {
    local source="$1"
    local target="$2"

    sed \
        -e "s|__PACKAGE_NAME__|$PACKAGE_NAME|g" \
        -e "s|__PACKAGE_DISPLAY_NAME__|$PACKAGE_DISPLAY_NAME|g" \
        -e "s|__PACKAGE_COMMENT__|$PACKAGE_COMMENT|g" \
        "$source" > "$target"
    chmod 0644 "$target"
}

workbuddy_stage_common_package_files() {
    local root="$1"
    local app_root="$root/opt/$PACKAGE_NAME"

    workbuddy_ensure_app_layout
    mkdir -p \
        "$root/opt" \
        "$root/usr/bin" \
        "$root/usr/share/applications" \
        "$root/usr/share/icons/hicolor/256x256/apps"
    rm -rf "$app_root"
    cp -aT "$APP_DIR" "$app_root"
    cp "$ICON_SOURCE" "$app_root/$PACKAGE_NAME.png"
    workbuddy_render_desktop_entry "$DESKTOP_TEMPLATE" "$root/usr/share/applications/$PACKAGE_NAME.desktop"
    cp "$ICON_SOURCE" "$root/usr/share/icons/hicolor/256x256/apps/$PACKAGE_NAME.png"
    workbuddy_write_launcher_stub "$root"
}

workbuddy_write_launcher_stub() {
    local root="$1"

    cat > "$root/usr/bin/$PACKAGE_NAME" <<SCRIPT
#!/usr/bin/env bash
exec /opt/$PACKAGE_NAME/start.sh "\$@"
SCRIPT
    chmod 0755 "$root/usr/bin/$PACKAGE_NAME"
}

workbuddy_normalize_permissions() {
    local root="$1"

    find "$root" -type d -exec chmod 0755 {} +
    find "$root" -type f \( -perm /u=x -o -perm /g=x -o -perm /o=x \) -exec chmod 0755 {} +
    find "$root" -type f ! \( -perm /u=x -o -perm /g=x -o -perm /o=x \) -exec chmod 0644 {} +
}

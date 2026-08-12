#!/bin/bash
set -Eeuo pipefail

# ============================================================================
# WorkBuddy AI for Linux — Installer
# Converts the macOS x64 WorkBuddy AI app to run on Linux.
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKBUDDY_APP_ID="${WORKBUDDY_APP_ID:-workbuddy-ai}"
WORKBUDDY_APP_DISPLAY_NAME="${WORKBUDDY_APP_DISPLAY_NAME:-WorkBuddy AI}"
INSTALL_ROOT="${WORKBUDDY_INSTALL_ROOT:-$SCRIPT_DIR}"
DEFAULT_INSTALL_DIR_NAME="workbuddy-ai-app"
INSTALL_DIR="${WORKBUDDY_INSTALL_DIR:-$INSTALL_ROOT/$DEFAULT_INSTALL_DIR_NAME}"
ELECTRON_VERSION="41.3.0"
ELECTRON_HEADERS_URL="${ELECTRON_HEADERS_URL:-${npm_config_disturl:-${NPM_CONFIG_DISTURL:-https://artifacts.electronjs.org/headers/dist}}}"
ELECTRON_MIRROR="${ELECTRON_MIRROR:-https://npmmirror.com/mirrors/electron/}"
MIN_BETTER_SQLITE3_VERSION_FOR_ELECTRON_41="12.9.0"
WORK_DIR="$(mktemp -d)"
ARCH="$(uname -m)"
ICON_SOURCE="$SCRIPT_DIR/assets/workbuddy-ai.png"

# ---- Source library helpers ----
. "$SCRIPT_DIR/scripts/lib/install-helpers.sh"
. "$SCRIPT_DIR/scripts/lib/process-detection.sh"
. "$SCRIPT_DIR/scripts/lib/dmg.sh"
. "$SCRIPT_DIR/scripts/lib/native-modules.sh"
. "$SCRIPT_DIR/scripts/lib/asar-patch.sh"
. "$SCRIPT_DIR/scripts/lib/workbuddy-install.sh"

# ---- Create start script ----
create_start_script() {
    local quoted_app_id
    quoted_app_id="$(shell_quote "$WORKBUDDY_APP_ID")"

    cat > "$INSTALL_DIR/start.sh" << SCRIPT
#!/bin/bash
set -euo pipefail

WORKBUDDY_LINUX_APP_ID=$quoted_app_id
export WORKBUDDY_LINUX_APP_ID
SCRIPT

    cat "$SCRIPT_DIR/launcher/workbuddy-start.sh.template" >> "$INSTALL_DIR/start.sh"

    chmod +x "$INSTALL_DIR/start.sh"
    info "Start script created"
}

# ---- Main ----
main() {
    echo "============================================" >&2
    echo "  WorkBuddy AI for Linux — Installer"         >&2
    echo "============================================" >&2
    echo ""                                             >&2

    parse_args "$@"
    validate_app_identity
    check_deps
    assert_install_target_not_running
    prepare_install

    local dmg_path=""
    if [ -n "$PROVIDED_DMG_PATH" ]; then
        [ -f "$PROVIDED_DMG_PATH" ] || error "Provided DMG not found: $PROVIDED_DMG_PATH"
        dmg_path="$(realpath "$PROVIDED_DMG_PATH")"
        info "Using provided DMG: $dmg_path"
    else
        dmg_path=$(get_dmg)
    fi

    local app_dir
    app_dir=$(extract_dmg "$dmg_path")
    [ "$(basename "$app_dir")" = "WorkBuddy AI.app" ] || error "Expected WorkBuddy AI.app, found: $(basename "$app_dir")"

    detect_electron_version "$app_dir"

    patch_asar "$app_dir"
    download_electron
    install_app
    cp "$ICON_SOURCE" "$INSTALL_DIR/workbuddy-ai.png"
    create_start_script

    echo ""                                             >&2
    echo "============================================" >&2
    info "Installation complete!"
    echo "  Run:  $INSTALL_DIR/start.sh"                >&2
    echo "============================================" >&2
}

if [ "${WORKBUDDY_INSTALLER_SOURCE_ONLY:-0}" != "1" ]; then
    main "$@"
fi

#!/bin/bash
# WorkBuddy ASAR extraction and Linux-native resource staging.
#
# Sourced by install.sh. Do not run directly.
# shellcheck shell=bash

print_patch_report_summary() {
    local patch_report="$1"
    [ -f "$patch_report" ] || return 0

    node - "$patch_report" "$SCRIPT_DIR/scripts/lib/patch-report.js" <<'NODE'
const fs = require("node:fs");
const reportPath = process.argv[2];
const helperPath = process.argv[3];
const { optionalDriftFromReport, summarizePatchReport } = require(helperPath);

const report = JSON.parse(fs.readFileSync(reportPath, "utf8"));
const summary = summarizePatchReport(report);
const fmt = (counts) => Object.entries(counts).map(([k, v]) => `${k}=${v}`).join(", ") || "none";

console.error("[INFO] patch summary:");
console.error(`  integrity failures: ${fmt(summary.groups.integrityFailures.statusCounts)}`);
console.error(`  required core: ${fmt(summary.groups.requiredCore.statusCounts)}`);
console.error(`  optional core: ${fmt(summary.groups.optionalCore.statusCounts)}`);

if (summary.enabledFeatures.length === 0) {
  console.error("  optional features: none enabled");
} else {
  console.error(`  enabled features: ${summary.enabledFeatures.join(", ")}`);
  const featureEntries = Object.entries(summary.groups.optionalFeatures.byFeature);
  if (featureEntries.length === 0) {
    console.error("  optional feature drift: none");
  } else {
    for (const [featureId, featureSummary] of featureEntries) {
      console.error(`  feature ${featureId}: ${fmt(featureSummary.statusCounts)}`);
    }
  }
}

const drift = optionalDriftFromReport(report);
if (drift.length > 0) {
  console.error(`[WARN] optional patches not fully applied (${drift.length}) — fix when convenient:`);
  for (const item of drift) {
    console.error(`  - ${item.name}: ${item.status}${item.reason ? ` (${item.reason})` : ""}`);
  }
}

const strategyDrift = [];
for (const patch of report.patches ?? []) {
  for (const entry of patch.strategies ?? []) {
    if (entry.strategy === "none") {
      strategyDrift.push(`${patch.name}: ${entry.group}=${entry.strategy}`);
    }
  }
}
if (strategyDrift.length > 0) {
  console.error(`[INFO] match strategies needing attention (${strategyDrift.length}):`);
  for (const line of strategyDrift) {
    console.error(`  - ${line}`);
  }
}
NODE
}

workbuddy_stage_system_ripgrep() {
    local app_extracted="$1"
    local ripgrep_dir="$app_extracted/cli/vendor/ripgrep"
    local target_dir
    local system_rg

    case "${ARCH:-$(uname -m)}" in
        x86_64) target_dir="$ripgrep_dir/x64-linux" ;;
        aarch64) target_dir="$ripgrep_dir/arm64-linux" ;;
        *) error "WorkBuddy bundled ripgrep is unsupported on architecture: ${ARCH:-$(uname -m)}" ;;
    esac

    system_rg="$(workbuddy_ripgrep_source)"
    [ -x "$system_rg" ] || error "ripgrep (rg) is required to stage WorkBuddy's Linux search tool"
    mkdir -p "$target_dir"
    cp "$system_rg" "$target_dir/rg"
    chmod 0755 "$target_dir/rg"
    info "Staged Linux ripgrep from $system_rg"
}

workbuddy_ripgrep_source() {
    local candidate

    if [ -n "${WORKBUDDY_RIPGREP_SOURCE:-}" ]; then
        candidate="$WORKBUDDY_RIPGREP_SOURCE"
    else
        # Prefer the distribution binary over a tool bundled by another
        # desktop app. The package builders declare ripgrep as a runtime
        # dependency for the staged binary's shared-library requirements.
        for candidate in /usr/bin/rg /bin/rg "$(command -v rg || true)"; do
            [ -x "$candidate" ] && break
        done
    fi
    [ -x "${candidate:-}" ] || error "ripgrep (rg) is required to stage WorkBuddy's Linux search tool"
    printf '%s\n' "$candidate"
}

workbuddy_fill_missing_unpacked_references() {
    local unpacked_root="$1"
    local system_rg
    local python_bin
    local target
    local -a ripgrep_targets=(
        "cli/vendor/ripgrep/x64-win32/rg.exe"
        "cli/vendor/ripgrep/x64-win32/ripgrep.node"
        "cli/vendor/ripgrep/x64-linux/ripgrep.node"
        "cli/vendor/ripgrep/arm64-linux/rg"
        "cli/vendor/ripgrep/arm64-linux/ripgrep.node"
        "cli/vendor/ripgrep/arm64-darwin/rg"
        "cli/vendor/ripgrep/arm64-darwin/ripgrep.node"
    )
    local -a python_targets=(
        "node_modules/@tencent/qimei-node/build/node_gyp_bins/python3"
        "node_modules/nunjucks/node_modules/fsevents/build/node_gyp_bins/python3"
    )

    system_rg="$(workbuddy_ripgrep_source)"
    python_bin="$(command -v python3 || true)"
    [ -x "$python_bin" ] || error "python3 is required to materialize WorkBuddy's ASAR resources"

    for target in "${ripgrep_targets[@]}"; do
        target="$unpacked_root/$target"
        [ -e "$target" ] && continue
        mkdir -p "$(dirname "$target")"
        cp "$system_rg" "$target"
        chmod 0755 "$target"
    done
    for target in "${python_targets[@]}"; do
        target="$unpacked_root/$target"
        [ -e "$target" ] && continue
        mkdir -p "$(dirname "$target")"
        cp "$python_bin" "$target"
        chmod 0755 "$target"
    done
}

workbuddy_stage_linux_pty() {
    local app_extracted="$1"
    local cli_root="$app_extracted/cli"
    local package_json="$cli_root/package.json"
    local pty_version
    local platform_package
    local staging_dir="$WORK_DIR/workbuddy-linux-pty"

    [ -f "$package_json" ] || error "WorkBuddy CLI package metadata is missing: $package_json"
    pty_version="$(node -p "require('$package_json').dependencies?.['@lydell/node-pty'] ?? ''" 2>/dev/null || true)"
    case "${ARCH:-$(uname -m)}" in
        x86_64) platform_package="@lydell/node-pty-linux-x64" ;;
        aarch64)
            platform_package="@lydell/node-pty-linux-arm64"
            ;;
        *) error "WorkBuddy bundled CLI PTY is unsupported on architecture: ${ARCH:-$(uname -m)}" ;;
    esac
    [ -n "$pty_version" ] || error "WorkBuddy CLI does not declare @lydell/node-pty"

    rm -rf "$staging_dir"
    mkdir -p "$staging_dir"
    npm install --prefix "$staging_dir" --no-save --package-lock=false --ignore-scripts \
        "$platform_package@$pty_version" >&2
    [ -d "$staging_dir/node_modules/$platform_package" ] || error "Could not install $platform_package@$pty_version"
    mkdir -p "$cli_root/node_modules/@lydell"
    rm -rf "$cli_root/node_modules/$platform_package"
    cp -a "$staging_dir/node_modules/$platform_package" "$cli_root/node_modules/@lydell/"
    info "Staged WorkBuddy CLI PTY package: $platform_package@$pty_version"
}

workbuddy_patch_linux_tray_menu() {
    local main_bundle="$1/main/index.js"

    [ -f "$main_bundle" ] || error "WorkBuddy main bundle is missing: $main_bundle"
    node "$SCRIPT_DIR/scripts/lib/workbuddy-asar-patches.js" "$main_bundle" >&2 || \
        error "Could not install the Linux WorkBuddy tray context menu patch"
}

# ---- Extract and prepare WorkBuddy app.asar ----
patch_asar() {
    local app_dir="$1"
    local resources_dir="$app_dir/Contents/Resources"
    local staged_resources_dir="$WORK_DIR/workbuddy-resources"

    [ -f "$resources_dir/app.asar" ] || error "app.asar not found in $resources_dir"

    info "Extracting app.asar..."
    cd "$WORK_DIR"
    # The macOS artifact's ASAR header references platform resources that are
    # intentionally absent from the x64 DMG. Copy those resources first, then
    # let asar materialize the complete application tree.
    mkdir -p "$staged_resources_dir"
    cp "$resources_dir/app.asar" "$staged_resources_dir/app.asar"
    cp -a "$resources_dir/app.asar.unpacked" "$staged_resources_dir/app.asar.unpacked"
    workbuddy_stage_system_ripgrep "$staged_resources_dir/app.asar.unpacked"
    workbuddy_fill_missing_unpacked_references "$staged_resources_dir/app.asar.unpacked"
    npx --yes asar extract "$staged_resources_dir/app.asar" app-extracted

    # Copy unpacked native modules if they exist
    if [ -d "$staged_resources_dir/app.asar.unpacked" ]; then
        cp -a "$staged_resources_dir/app.asar.unpacked/." app-extracted/
    fi

    # macOS-only modules are not loadable on Linux. Their call sites are
    # platform-gated by upstream, so deleting these avoids accidental loads.
    rm -rf "$WORK_DIR/app-extracted/node_modules/@tencent/qimei-node"
    find "$WORK_DIR/app-extracted" -name '*.node' -exec sh -c 'file "$1" | grep -q "Mach-O" && rm -f "$1" || true' _ {} \;

    # KDE/Wayland StatusNotifier hosts do not reliably forward Electron's
    # transient right-click event. Bind the menu directly so the tray always
    # offers a persistent Quit action after close-to-tray.
    workbuddy_patch_linux_tray_menu "$WORK_DIR/app-extracted"

    # Build native modules in clean environment and copy back
    APP_REQUIRES_PARCEL_WATCHER=0
    build_native_modules "$WORK_DIR/app-extracted"
    workbuddy_stage_linux_pty "$WORK_DIR/app-extracted"

    # Repack
    info "Repacking WorkBuddy app.asar..."
    cd "$WORK_DIR"
    (cd app-extracted && find . -type f | LC_ALL=C sort | sed 's#^\./##') > "$WORK_DIR/app.asar.ordering"
    # WorkBuddy resolves its bundled CLI through app.asar.unpacked. Keeping
    # the complete CLI tree external also preserves its executable entrypoints
    # and vendor assets in the layout the upstream main process expects.
    npx asar pack app-extracted app.asar --ordering "$WORK_DIR/app.asar.ordering" \
        --unpack "{*.node,*.so,*.dylib}" --unpack-dir "cli" 2>/dev/null

    info "WorkBuddy app.asar prepared"
}

inspect_rebuild_candidate() {
    local app_dir="$1"
    local dmg_path="$2"
    local resources_dir="$app_dir/Contents/Resources"
    local inspect_dir="$WORK_DIR/inspect-app-extracted"
    local report_dir="${REPORT_DIR:-$(default_rebuild_report_dir)}"
    local patch_report
    local rebuild_report

    [ -f "$resources_dir/app.asar" ] || error "app.asar not found in $resources_dir"

    report_dir="$(prepare_rebuild_report_dir "$report_dir")"
    patch_report="$report_dir/patch-report.json"
    rebuild_report="$report_dir/rebuild-report.json"

    info "Inspecting app.asar without changing the active app..."
    cd "$WORK_DIR"
    npx --yes asar extract "$resources_dir/app.asar" "$inspect_dir"

    if [ -d "$resources_dir/app.asar.unpacked" ]; then
        cp -r "$resources_dir/app.asar.unpacked/"* "$inspect_dir/" 2>/dev/null || true
    fi

    node "$SCRIPT_DIR/scripts/patch-linux-window-ui.js" --report-json "$patch_report" "$inspect_dir"
    write_rebuild_report_json "$rebuild_report" "$dmg_path" "$ELECTRON_VERSION" "$patch_report" ""

    info "Patch report: $patch_report"
    info "Rebuild report: $rebuild_report"
    print_patch_report_summary "$patch_report"
}

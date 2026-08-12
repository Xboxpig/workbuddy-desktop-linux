#!/bin/bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
. "$REPO_DIR/scripts/lib/workbuddy-package-common.sh"

APP_DIR="${APP_DIR_OVERRIDE:-$REPO_DIR/workbuddy-ai-app}"
DIST_DIR="${DIST_DIR_OVERRIDE:-$REPO_DIR/dist}"
SPEC_TEMPLATE="$REPO_DIR/packaging/linux/workbuddy-ai.spec"
DESKTOP_TEMPLATE="$REPO_DIR/packaging/linux/workbuddy-ai.desktop"

PACKAGE_NAME="${PACKAGE_NAME:-workbuddy-ai}"
PACKAGE_DISPLAY_NAME="${PACKAGE_DISPLAY_NAME:-WorkBuddy AI}"
PACKAGE_COMMENT="${PACKAGE_COMMENT:-Run WorkBuddy AI on Linux}"
PACKAGE_WITH_UPDATER="${PACKAGE_WITH_UPDATER:-0}"
PACKAGE_VERSION="${PACKAGE_VERSION:-$(date -u +%Y.%m.%d.%H%M%S)}"
RPM_BINARY_PAYLOAD="${RPM_BINARY_PAYLOAD:-}"
ICON_SOURCE="$(workbuddy_resolve_icon)"

map_arch() {
    case "$(uname -m)" in
        x86_64|aarch64) uname -m ;;
        armv7l) printf '%s\n' armv7hl ;;
        *) workbuddy_error "Unsupported architecture: $(uname -m)" ;;
    esac
}

rpm_version_parts() {
    RPM_VERSION="${PACKAGE_VERSION%%+*}"
    RPM_RELEASE="${PACKAGE_VERSION#*+}"
    [ "$RPM_RELEASE" = "$PACKAGE_VERSION" ] && RPM_RELEASE=1
}

main() {
    workbuddy_require_no_wrapper_updater
    workbuddy_ensure_app_layout
    workbuddy_ensure_file "$SPEC_TEMPLATE" "RPM spec template"
    workbuddy_ensure_file "$DESKTOP_TEMPLATE" "desktop template"
    workbuddy_ensure_file "$ICON_SOURCE" "icon"
    command -v rpmbuild >/dev/null 2>&1 || workbuddy_error "rpmbuild is required (install rpm-build)"

    local arch
    arch="$(map_arch)"
    rpm_version_parts

    local build_root
    build_root="$(mktemp -d)"
    trap "rm -rf '$build_root'" EXIT
    local staging_root="$build_root/STAGING"
    workbuddy_stage_common_package_files "$staging_root"
    workbuddy_normalize_permissions "$staging_root"

    local spec_file="$build_root/workbuddy-ai.spec"
    sed \
        -e "s/__PACKAGE_NAME__/$PACKAGE_NAME/g" \
        -e "s/__RPM_VERSION__/$RPM_VERSION/g" \
        -e "s/__RPM_RELEASE__/$RPM_RELEASE/g" \
        -e "s|__RPM_STAGING_DIR__|$staging_root|g" \
        -e "s/__ARCH__/$arch/g" \
        "$SPEC_TEMPLATE" > "$spec_file"

    local rpmbuild_dir="$build_root/rpmbuild"
    mkdir -p "$rpmbuild_dir/RPMS" "$rpmbuild_dir/SRPMS" "$rpmbuild_dir/BUILD" "$rpmbuild_dir/SOURCES" "$rpmbuild_dir/SPECS"
    mkdir -p "$DIST_DIR"
    local -a rpmbuild_args=(
        -bb
        --define "_rpmdir $rpmbuild_dir/RPMS"
        --define "_srcrpmdir $rpmbuild_dir/SRPMS"
        --define "_builddir $rpmbuild_dir/BUILD"
        --define "_sourcedir $rpmbuild_dir/SOURCES"
        --define "_specdir $build_root"
        --define "_build_name_fmt %{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}.rpm"
    )
    [ -n "$RPM_BINARY_PAYLOAD" ] && rpmbuild_args+=(--define "_binary_payload $RPM_BINARY_PAYLOAD")
    rpmbuild_args+=("$spec_file")
    workbuddy_info "Building $PACKAGE_NAME-$RPM_VERSION-$RPM_RELEASE.$arch.rpm"
    rpmbuild "${rpmbuild_args[@]}" >&2

    local rpm_file output_file
    rpm_file="$(find "$rpmbuild_dir/RPMS" -name '*.rpm' -print -quit)"
    [ -f "$rpm_file" ] || workbuddy_error "rpmbuild did not produce an RPM"
    output_file="$DIST_DIR/$PACKAGE_NAME-$RPM_VERSION-$RPM_RELEASE.$arch.rpm"
    cp "$rpm_file" "$output_file"
    workbuddy_info "Built package: $output_file"
}

main "$@"

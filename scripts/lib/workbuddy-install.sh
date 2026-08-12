#!/bin/bash
# Final WorkBuddy app staging into the generated Linux application directory.
#
# Sourced by install.sh. Do not run directly.
# shellcheck shell=bash

install_app() {
    cp "$WORK_DIR/app.asar" "$INSTALL_DIR/resources/"
    if [ -d "$WORK_DIR/app.asar.unpacked" ]; then
        # WorkBuddy's main process resolves CLI metadata and executables from
        # app.asar.unpacked, so keep the tree adjacent to app.asar.
        cp -a "$WORK_DIR/app.asar.unpacked" "$INSTALL_DIR/resources/"
    fi
    info "WorkBuddy app.asar installed"
}

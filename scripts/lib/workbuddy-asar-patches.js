#!/usr/bin/env node
"use strict";

const fs = require("node:fs");
const path = require("node:path");

const trayClickHandler = 'this.tray.on("click", () => this.showFromTray());';
const legacyTrayMenuHandler = 'this.tray.on("right-click", () => this.tray?.popUpContextMenu(contextMenu));';
const trayMenuAnchor = `${trayClickHandler}\n\t\t\t${legacyTrayMenuHandler}`;
const persistentTrayMenu = `this.tray.setContextMenu(contextMenu);\n\t\t\t${trayClickHandler}`;

function countOccurrences(source, needle) {
    return source.split(needle).length - 1;
}

function patchLinuxTrayMenu(source) {
    const pendingCount = countOccurrences(source, trayMenuAnchor);
    const appliedCount = countOccurrences(source, persistentTrayMenu);

    if (pendingCount === 0 && appliedCount === 1) {
        return { source, status: "already-applied" };
    }
    if (pendingCount !== 1 || appliedCount !== 0) {
        throw new Error(
            `Could not identify exactly one WorkBuddy tray menu initializer ` +
            `(pending=${pendingCount}, applied=${appliedCount}).`,
        );
    }

    return {
        source: source.replace(trayMenuAnchor, persistentTrayMenu),
        status: "applied",
    };
}

function patchLinuxTrayMenuFile(filePath) {
    const source = fs.readFileSync(filePath, "utf8");
    const result = patchLinuxTrayMenu(source);
    if (result.status === "applied") fs.writeFileSync(filePath, result.source, "utf8");
    return result;
}

module.exports = {
    legacyTrayMenuHandler,
    patchLinuxTrayMenu,
    patchLinuxTrayMenuFile,
    persistentTrayMenu,
    trayMenuAnchor,
};

if (require.main === module) {
    const [filePath] = process.argv.slice(2);
    if (!filePath) {
        console.error(`Usage: ${path.basename(process.argv[1])} <main-index.js>`);
        process.exitCode = 2;
    } else {
        const result = patchLinuxTrayMenuFile(filePath);
        console.error(`[INFO] WorkBuddy Linux tray menu patch: ${result.status}`);
    }
}

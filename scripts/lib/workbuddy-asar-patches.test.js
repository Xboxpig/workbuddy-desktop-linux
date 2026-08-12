"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");

const {
    legacyTrayMenuHandler,
    patchLinuxTrayMenu,
    persistentTrayMenu,
    trayMenuAnchor,
} = require("./workbuddy-asar-patches");

test("patchLinuxTrayMenu installs a persistent Linux tray context menu", () => {
    const source = `before\n\t\t\t${trayMenuAnchor}\nafter`;

    const result = patchLinuxTrayMenu(source);

    assert.equal(result.status, "applied");
    assert.match(result.source, new RegExp(persistentTrayMenu.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")));
    assert.doesNotMatch(result.source, new RegExp(legacyTrayMenuHandler.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")));
});

test("patchLinuxTrayMenu is idempotent", () => {
    const source = `before\n\t\t\t${persistentTrayMenu}\nafter`;

    const result = patchLinuxTrayMenu(source);

    assert.equal(result.status, "already-applied");
    assert.equal(result.source, source);
});

test("patchLinuxTrayMenu rejects upstream drift", () => {
    assert.throws(
        () => patchLinuxTrayMenu("this.tray.on(\"click\", () => this.showFromTray());"),
        /Could not identify exactly one WorkBuddy tray menu initializer/,
    );
});

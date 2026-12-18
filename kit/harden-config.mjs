#!/usr/bin/env node
// Applies RS defaults to a freshly onboarded config. Only run at first
// setup; later user changes are never overwritten by upgrades.
// Usage: node harden-config.mjs <openclaw.json>
import { readFileSync, writeFileSync } from "node:fs";

const path = process.argv[2];
if (!path) {
  console.error("usage: harden-config.mjs <openclaw.json>");
  process.exit(2);
}
const config = JSON.parse(readFileSync(path, "utf8"));

config.gateway = {
  ...(config.gateway || {}),
  mode: "local",
  bind: "loopback",
  port: 18789,
  tailscale: { mode: "off" },
};
// No daily update-check / telemetry phone-home from the phone kit.
config.update = { ...(config.update || {}), checkOnStart: false };
config.telemetry = { ...(config.telemetry || {}), enabled: false };

config.tools = config.tools || {};
config.tools.exec = {
  ...(config.tools.exec || {}),
  mode: "ask",
  applyPatch: { workspaceOnly: true },
};

config.agents = config.agents || {};
config.agents.entries = config.agents.entries || {};
if (config.agents.entries.main) {
  config.agents.entries.main.newSessionPermissionMode = "guarded";
}

writeFileSync(path, JSON.stringify(config, null, 2) + "\n");
console.log("RS config defaults applied (loopback, telemetry off, exec ask)");

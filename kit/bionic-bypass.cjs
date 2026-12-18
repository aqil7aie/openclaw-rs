// Termux/Bionic compatibility preload for the RS kit.
// Some Android Node builds throw from os.networkInterfaces() or report a
// wrong home directory. Keep the gateway alive without changing app code.
const os = require("node:os");

const originalNetworkInterfaces = os.networkInterfaces.bind(os);
os.networkInterfaces = function networkInterfaces() {
  try {
    return originalNetworkInterfaces() || {};
  } catch {
    return {};
  }
};

if (process.env.HOME) {
  os.homedir = function homedir() {
    return process.env.HOME;
  };
}

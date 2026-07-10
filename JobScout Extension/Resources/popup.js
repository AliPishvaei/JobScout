import { getProfile } from "./storage.mjs";
import { computeFills } from "./fill-core.mjs";
import { GREENHOUSE_FIELDS } from "./fields.mjs";

const api = globalThis.browser ?? globalThis.chrome;
const statusEl = document.getElementById("status");

function setStatus(text) { statusEl.textContent = text; }

document.getElementById("fill").addEventListener("click", async () => {
  const profile = await getProfile();
  const entries = computeFills(GREENHOUSE_FIELDS, profile);
  if (entries.length === 0) {
    setStatus("No profile saved — open Edit profile.");
    return;
  }
  const [tab] = await api.tabs.query({ active: true, currentWindow: true });
  try {
    const response = await api.tabs.sendMessage(tab.id, { type: "fill", entries });
    setStatus(response ? `Filled ${response.filled} fields.` : "No application form found on this page.");
  } catch {
    setStatus("No application form found on this page.");
  }
});

document.getElementById("options").addEventListener("click", (e) => {
  e.preventDefault();
  api.runtime.openOptionsPage();
});

const api = globalThis.browser ?? globalThis.chrome;

function applyEntries(entries) {
  let filled = 0;
  for (const entry of entries) {
    for (const selector of entry.selectors) {
      const el = document.querySelector(selector);
      if (el) {
        const proto = el instanceof HTMLTextAreaElement ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
        const setter = Object.getOwnPropertyDescriptor(proto, "value").set;
        setter.call(el, entry.value);
        el.dispatchEvent(new Event("input", { bubbles: true }));
        el.dispatchEvent(new Event("change", { bubbles: true }));
        filled++;
        break;
      }
    }
  }
  return filled;
}

api.runtime.onMessage.addListener((msg, sender, sendResponse) => {
  if (msg && msg.type === "fill") {
    sendResponse({ filled: applyEntries(msg.entries) });
  }
  return true;
});

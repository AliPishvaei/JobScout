import { getProfile, saveProfile } from "./storage.mjs";
import { parseProfileJSON, EMPTY_PROFILE } from "./profile-json.mjs";

const fields = Object.keys(EMPTY_PROFILE);
const msg = document.getElementById("msg");

function fillForm(profile) {
  for (const key of fields) document.getElementById(key).value = profile[key] ?? "";
}

function readForm() {
  const profile = { ...EMPTY_PROFILE };
  for (const key of fields) profile[key] = document.getElementById(key).value;
  return profile;
}

getProfile().then(fillForm);

document.getElementById("import").addEventListener("click", () => {
  const { profile, error } = parseProfileJSON(document.getElementById("paste").value);
  if (error) { msg.textContent = error; return; }
  fillForm(profile);
  msg.textContent = "Imported — review and Save.";
});

document.getElementById("save").addEventListener("click", async () => {
  await saveProfile(readForm());
  msg.textContent = "Saved.";
});

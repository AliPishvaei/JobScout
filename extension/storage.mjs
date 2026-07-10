import { EMPTY_PROFILE } from "./profile-json.mjs";

const api = globalThis.browser ?? globalThis.chrome;
const KEY = "profile";

export async function getProfile() {
  const result = await api.storage.local.get(KEY);
  return { ...EMPTY_PROFILE, ...(result[KEY] ?? {}) };
}

export async function saveProfile(profile) {
  await api.storage.local.set({ [KEY]: profile });
}

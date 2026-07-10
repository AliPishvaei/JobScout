export const EMPTY_PROFILE = {
  firstName: "", lastName: "", preferredName: "",
  email: "", phone: "", linkedIn: "", website: ""
};

export function parseProfileJSON(text) {
  let raw;
  try {
    raw = JSON.parse(text);
  } catch {
    return { profile: null, error: "That doesn't look like valid JSON." };
  }
  if (typeof raw !== "object" || raw === null || Array.isArray(raw)) {
    return { profile: null, error: "Expected a JSON object." };
  }
  const profile = { ...EMPTY_PROFILE };
  for (const key of Object.keys(EMPTY_PROFILE)) {
    if (typeof raw[key] === "string") profile[key] = raw[key];
  }
  return { profile, error: null };
}

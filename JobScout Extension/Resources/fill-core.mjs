export function computeFills(fieldMap, profile) {
  const entries = [];
  for (const key of Object.keys(fieldMap)) {
    const value = profile[key];
    if (typeof value === "string" && value !== "") {
      entries.push({ selectors: fieldMap[key], value });
    }
  }
  return entries;
}

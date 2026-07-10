import { test } from "node:test";
import assert from "node:assert/strict";
import { GREENHOUSE_FIELDS } from "../fields.mjs";
import { computeFills } from "../fill-core.mjs";

test("greenhouse map has core fields", () => {
  assert.equal(GREENHOUSE_FIELDS.firstName[0], "#first_name");
  assert.equal(GREENHOUSE_FIELDS.email[0], "#email");
  assert.ok(GREENHOUSE_FIELDS.phone);
});

test("computeFills skips empty and unmapped, keeps order", () => {
  const profile = { firstName: "Ali", lastName: "P", preferredName: "", email: "a@b.com", phone: "", linkedIn: "", website: "" };
  const entries = computeFills(GREENHOUSE_FIELDS, profile);
  assert.deepEqual(entries[0], { selectors: GREENHOUSE_FIELDS.firstName, value: "Ali" });
  assert.deepEqual(entries[1], { selectors: GREENHOUSE_FIELDS.lastName, value: "P" });
  assert.ok(entries.every(e => e.value !== ""));
  assert.ok(entries.some(e => e.value === "a@b.com"));
});

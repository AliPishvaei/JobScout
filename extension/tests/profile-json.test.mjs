import { test } from "node:test";
import assert from "node:assert/strict";
import { parseProfileJSON, EMPTY_PROFILE } from "../profile-json.mjs";

test("parses valid profile json", () => {
  const { profile, error } = parseProfileJSON('{"firstName":"Ali","email":"a@b.com"}');
  assert.equal(error, null);
  assert.equal(profile.firstName, "Ali");
  assert.equal(profile.email, "a@b.com");
  assert.equal(profile.phone, "");
});

test("reports error on malformed json", () => {
  const { profile, error } = parseProfileJSON("{not json");
  assert.equal(profile, null);
  assert.ok(error);
});

test("reports error on json array", () => {
  const { profile, error } = parseProfileJSON("[]");
  assert.equal(profile, null);
  assert.ok(error);
});

test("EMPTY_PROFILE has all seven keys blank", () => {
  assert.deepEqual(Object.keys(EMPTY_PROFILE).sort(),
    ["email","firstName","lastName","linkedIn","phone","preferredName","website"]);
});

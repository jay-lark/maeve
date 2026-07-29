import { test } from "node:test";
import assert from "node:assert/strict";
import { formatElapsed } from "./format.ts";

test("0 seconds", () => {
  assert.equal(formatElapsed(0), "0:00");
});

test("single-digit seconds", () => {
  assert.equal(formatElapsed(9), "0:09");
});

test("over a minute", () => {
  assert.equal(formatElapsed(65), "1:05");
});

test("ten minutes exactly", () => {
  assert.equal(formatElapsed(600), "10:00");
});

test("negative or non-finite input clamps to 0:00", () => {
  assert.equal(formatElapsed(-5), "0:00");
  assert.equal(formatElapsed(NaN), "0:00");
  assert.equal(formatElapsed(Infinity), "0:00");
});

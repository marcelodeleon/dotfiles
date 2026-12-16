import assert from "node:assert/strict";
import { mkdtemp, mkdir, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import {
  buildImplementationPrompt,
  discoverPlans,
  parsePlan,
} from "./plans.js";

const PLAN = `# Build plan picker

**Purpose:** Remove repetitive plan handoff.
**Status:** Draft
**Owner:** Marcelo
**Last updated:** 2026-12-01
`;

test("parsePlan reads required picker metadata", () => {
  const plan = parsePlan(PLAN, "/tmp/plans/tool/picker.md", "/tmp/plans");
  assert.deepEqual(plan, {
    path: "/tmp/plans/tool/picker.md",
    relativePath: "tool/picker.md",
    title: "Build plan picker",
    status: "Draft",
    purpose: "Remove repetitive plan handoff.",
    lastUpdated: "2026-12-01",
    completed: false,
  });
  assert.equal(parsePlan("# Notes\n", "/tmp/notes.md", "/tmp"), undefined);
});

test("parsePlan recognizes completed status case-insensitively", () => {
  const plan = parsePlan(
    PLAN.replace("Draft", "completed"),
    "/tmp/plans/tool/picker.md",
    "/tmp/plans",
  );
  assert.equal(plan?.completed, true);
});

test("discoverPlans recurses, ignores non-plans, and puts completed last", async () => {
  const root = await mkdtemp(join(tmpdir(), "pi-plans-"));
  await mkdir(join(root, "product", "nested"), { recursive: true });
  await writeFile(join(root, "README.md"), "# Plans\n", "utf8");
  await writeFile(join(root, "product", "active.md"), PLAN, "utf8");
  await writeFile(
    join(root, "product", "nested", "done.md"),
    PLAN.replace("Build plan picker", "Older completed plan")
      .replace("Draft", "Completed")
      .replace("2026-12-01", "2026-11-30"),
    "utf8",
  );

  const plans = await discoverPlans(root);
  assert.deepEqual(
    plans.map((plan) => [plan.title, plan.completed]),
    [
      ["Build plan picker", false],
      ["Older completed plan", true],
    ],
  );
});

test("implementation prompt preserves target cwd and completion guard", () => {
  const plan = parsePlan(PLAN, "/tmp/plans/tool/picker.md", "/tmp/plans");
  assert.ok(plan);
  const prompt = buildImplementationPrompt(plan, "/tmp/product");
  assert.match(prompt, /\/tmp\/plans\/tool\/picker\.md/);
  assert.match(prompt, /\/tmp\/product/);
  assert.match(prompt, /Only after.*validation passes/s);
  assert.match(prompt, /leave the status unchanged/);
});

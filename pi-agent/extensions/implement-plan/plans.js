import { readdir, readFile } from "node:fs/promises";
import { homedir } from "node:os";
import { relative, resolve } from "node:path";

const SKIPPED_DIRECTORIES = new Set([".git", "node_modules"]);
const STATUS_PATTERN = /^\*\*Status:\*\*\s*(.+?)\s*$/im;
const UPDATED_PATTERN = /^\*\*Last updated:\*\*\s*(.+?)\s*$/im;
const PURPOSE_PATTERN = /^\*\*Purpose:\*\*\s*(.+?)\s*$/im;

export function expandHome(path) {
  if (path === "~") return homedir();
  if (path.startsWith("~/")) return resolve(homedir(), path.slice(2));
  return resolve(path);
}

export function parsePlan(content, path, plansRoot) {
  const title = content.match(/^#\s+(.+?)\s*$/m)?.[1]?.trim();
  const status = content.match(STATUS_PATTERN)?.[1]?.trim();
  if (!title || !status) return undefined;

  return {
    path: resolve(path),
    relativePath: relative(plansRoot, path),
    title,
    status,
    purpose: content.match(PURPOSE_PATTERN)?.[1]?.trim() ?? "",
    lastUpdated: content.match(UPDATED_PATTERN)?.[1]?.trim() ?? "",
    completed: status.toLowerCase() === "completed",
  };
}

async function markdownFiles(directory) {
  const files = [];
  const entries = await readdir(directory, { withFileTypes: true });
  entries.sort((left, right) => left.name.localeCompare(right.name));

  for (const entry of entries) {
    if (entry.name.startsWith(".")) continue;
    const path = resolve(directory, entry.name);
    if (entry.isDirectory()) {
      if (!SKIPPED_DIRECTORIES.has(entry.name)) {
        files.push(...(await markdownFiles(path)));
      }
    } else if (entry.isFile() && entry.name.endsWith(".md")) {
      files.push(path);
    }
  }
  return files;
}

export async function discoverPlans(root) {
  const plansRoot = expandHome(root);
  const plans = [];
  for (const path of await markdownFiles(plansRoot)) {
    const plan = parsePlan(await readFile(path, "utf8"), path, plansRoot);
    if (plan) plans.push(plan);
  }

  return plans.sort((left, right) => {
    if (left.completed !== right.completed) return left.completed ? 1 : -1;
    const updated = right.lastUpdated.localeCompare(left.lastUpdated);
    return updated || left.title.localeCompare(right.title);
  });
}

export function buildImplementationPrompt(plan, cwd) {
  return `Implement the plan at:

${plan.path}

Target repository (current Pi working directory):

${cwd}

Read the plan completely before changing code. Follow all repository instructions. Implement the full approved scope, run every required validation, and review the final diff.

Only after the implementation is complete and required validation passes, update the plan's Status to Completed and Last updated to the current date. Follow the plans repository guidance for completed plans. If implementation is partial, blocked, or validation fails, leave the status unchanged and report the blocker.`;
}

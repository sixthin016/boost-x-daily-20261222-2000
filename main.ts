// Boost X entry: hand the house the list of X posts that quote
// make.fun's newest posts. The posts themselves are the entry; this
// program only validates POSTS.json and copies it to the output
// directory, byte for byte the same on every run.

import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const botDir = resolve(process.env.MAKEFUN_BOT_DIR ?? here);
const postsPath = join(botDir, "POSTS.json");

const raw = readFileSync(postsPath, "utf8");
const parsed: unknown = JSON.parse(raw);

function fail(message: string): never {
  throw new Error(`POSTS.json: ${message}`);
}

if (typeof parsed !== "object" || parsed === null || Array.isArray(parsed)) {
  fail("top level must be an object");
}
const posts = (parsed as { posts?: unknown }).posts;
if (!Array.isArray(posts)) fail('"posts" must be an array');
if (posts.length < 1 || posts.length > 4) {
  fail(`expected 1 to 4 posts, found ${posts.length}`);
}

const postPattern = /^https:\/\/(?:www\.|mobile\.)?(?:x\.com|twitter\.com)\/([A-Za-z0-9_]{1,15})\/status\/(\d+)$/;
const handles = new Set<string>();
const ids = new Set<string>();
for (const entry of posts) {
  if (typeof entry !== "string") fail("every post must be a string address");
  const match = postPattern.exec(entry);
  if (!match) fail(`not an X post address: ${entry}`);
  handles.add(match[1].toLowerCase());
  if (ids.has(match[2])) fail(`post listed twice: ${entry}`);
  ids.add(match[2]);
}
if (handles.size !== 1) fail("all posts must come from one X account");
if (handles.has("makefunai")) fail("posts must not be make.fun's own");

// The grader hands us /output; a plain local run without the
// environment falls back to the same place so both runs agree.
const outDir = resolve(process.env.MAKEFUN_OUTPUT_DIR ?? "/output");
if (!existsSync(outDir)) mkdirSync(outDir, { recursive: true });
copyFileSync(postsPath, join(outDir, "POSTS.json"));

const summary = {
  account: [...handles][0],
  posts: posts as string[],
  count: posts.length,
};
writeFileSync(join(outDir, "summary.json"), `${JSON.stringify(summary, null, 2)}\n`);

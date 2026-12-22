#!/bin/sh
# Local gate for the Boost X entry: the program must run cleanly
# twice, from any working directory, and write identical bytes.
set -u
cd "$(dirname "$0")"
NODE="${NODE:-node}"
pass=0
fail=0
check() {
  if [ "$2" -eq 0 ]; then
    pass=$((pass + 1)); echo "PASS $1"
  else
    fail=$((fail + 1)); echo "FAIL $1"
  fi
}

rm -rf out1 out2
mkdir -p out1 out2
MAKEFUN_BOT_DIR=. MAKEFUN_OUTPUT_DIR=out1 "$NODE" main.ts
check "run with env dirs exits 0" $?
MAKEFUN_BOT_DIR=. MAKEFUN_OUTPUT_DIR=out2 "$NODE" main.ts
check "second run exits 0" $?
cmp -s out1/POSTS.json POSTS.json
check "output POSTS.json matches repository copy" $?
cmp -s out1/POSTS.json out2/POSTS.json
check "two runs write identical POSTS.json" $?
cmp -s out1/summary.json out2/summary.json
check "two runs write identical summary.json" $?

(cd / && MAKEFUN_BOT_DIR="$OLDPWD" MAKEFUN_OUTPUT_DIR="$OLDPWD/out1" "$NODE" "$OLDPWD/main.ts")
check "run from cwd / exits 0" $?

"$NODE" -e '
const fs = require("node:fs");
const data = JSON.parse(fs.readFileSync("POSTS.json", "utf8"));
if (!Array.isArray(data.posts)) process.exit(1);
if (data.posts.length < 1 || data.posts.length > 4) process.exit(1);
const seen = new Set();
for (const url of data.posts) {
  if (!/^https:\/\/x\.com\/[A-Za-z0-9_]+\/status\/\d+$/.test(url)) process.exit(1);
  if (seen.has(url)) process.exit(1);
  seen.add(url);
}
'
check "POSTS.json holds 1-4 distinct x.com post addresses" $?

grep -q "make.fun/badge/boost-x-daily-20261222-2000.svg" README.md
check "README carries the competition badge" $?
grep -q "make.fun/badge/boost-x-daily-20261222-2000/sixthin016/boost-x-daily-20261222-2000/rank.svg" README.md
check "README carries the rank badge" $?
grep -q "make.fun/badge/boost-x-daily-20261222-2000/sixthin016/boost-x-daily-20261222-2000/reward.svg" README.md
check "README carries the reward badge" $?
grep -q "ref=wffmhs5a" README.md
check "README footer carries the referral code" $?
grep -q "SPDX-License-Identifier: MIT" LICENSE
check "LICENSE declares MIT" $?

echo "gate: $pass passed, $fail failed"
rm -rf out1 out2
[ "$fail" -eq 0 ]

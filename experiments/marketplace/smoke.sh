#!/usr/bin/env bash
# Integration test: only mise.toml crosses into the consumer project.
set -euo pipefail
source_dir=$(cd -- "$(dirname -- "$0")" && pwd)
trial=$(mktemp -d /tmp/mise-marketplace-test-XXXXXX)
export MISE_GLOBAL_CONFIG_FILE="$trial/empty.toml"
touch "$MISE_GLOBAL_CONFIG_FILE"
mkdir "$trial/project"
cp "$source_dir/mise.toml" "$trial/project/mise.toml"
cd "$trial/project"
mise trust mise.toml
mise install
mise run harness:version | grep -Fx 'aia-harness 0.24.8'
mise run market:list > "$trial/catalog.json"
mise run harness:scan > "$trial/scan.json"
mise run harness:claude:plan > "$trial/plan.json"
mise run harness:claude:dry-run > "$trial/dry-run.json"
test "$(find . -type f | wc -l)" -eq 1
mise exec -- node --input-type=module - "$trial" <<'JS'
import fs from 'node:fs';
import assert from 'node:assert/strict';
const root = process.argv[2];
const read = name => JSON.parse(fs.readFileSync(`${root}/${name}.json`, 'utf8'));
assert.equal(read('scan').root, `${root}/project`);
assert.ok(read('catalog').plugins.some(p => p.name === 'aia-harness'));
assert.ok(read('plan').artifacts.length > 0);
assert.equal(read('dry-run').errors.length, 0);
JS
mise run agent:setup
mise run agent:setup:claude
cp AGENTS.md "$trial/agents-before"
cp CLAUDE.md "$trial/claude-before"
if mise run agent:setup; then echo 'ERROR: overwrote AGENTS.md' >&2; exit 1; fi
if mise run agent:setup:claude; then echo 'ERROR: overwrote CLAUDE.md' >&2; exit 1; fi
cmp AGENTS.md "$trial/agents-before"
cmp CLAUDE.md "$trial/claude-before"
mise lock
mise --locked install
printf 'PASS: install, registry, scan, plan, dry-run, setup, overwrite protection, lock.\nRetained: %s\n' "$trial"

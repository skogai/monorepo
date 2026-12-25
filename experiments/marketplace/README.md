# Mise marketplace integration 0.0.1

Mise is the package manager. This replaces the Python prototype: no custom
installer, duplicate catalog, or installation database remains.

Copy **only `mise.toml`** into a fresh external project:

```sh
mkdir /tmp/my-mise-market
cp mise.toml /tmp/my-mise-market/
cd /tmp/my-mise-market
mise trust
mise install
mise run market:list
mise run harness:scan
mise run agent:setup         # AGENTS.md
# Or: mise run agent:setup:claude  # CLAUDE.md
mise lock
```

Requires mise 2026.11.5+ and a POSIX shell. Tested on Linux. Inspect the config
before trusting it. In an existing project, merge its tools/tasks deliberately;
do not overwrite your mise.toml. Both setup tasks refuse existing instruction
files. Commit mise.toml and the generated mise.lock; use `mise --locked install`
for subsequent installations. Mise also loads any global tool configuration.

## What was ported

- The existing marketplace entry's pinned Git revision becomes an HTTP tool
  declaration. Mise downloads, checksum-verifies, extracts, stores, and activates
  the archive. No custom plugin is needed.
- The registry's existing `registry.json` remains the catalog exposed by
  `market:list`; it is read from the installed archive.
- The existing `aia-harness` CLI is exposed through mise tasks. Its Node runtime
  is an ordinary `[tools]` dependency. No application logic was rewritten.
- Explicit setup tasks write minimal agent instructions pointing to those tasks.
- Mise owns executable resolution and lockfiles. There is no Python bootstrap.

The integration version is **0.0.1**, while upstream aia-harness remains
**0.24.8**. Its tool label includes the source revision to distinguish snapshots.
The archive URL is fixed, so changing the version label alone does not upgrade
it. To upgrade, review and update the commit URL, checksum, version label and
lockfile together. This is a curated mapping for the current single registry
entry, not automatic conversion of arbitrary future plugins.

## Available tasks

- `market:list`: print the installed source catalog.
- `harness:version`: show the upstream version.
- `harness:scan`: read-only project diagnosis as JSON.
- `harness:claude:plan`: preview Claude-specific generated artifacts.
- `harness:claude:dry-run`: preview application without writing artifacts.
- `harness:claude:apply`: explicitly WRITE upstream Claude configuration.
- `agent:setup`: create minimal AGENTS.md, refusing overwrite.
- `agent:setup:claude`: create minimal CLAUDE.md, refusing overwrite.

Scan, plan, and apply run at the consuming config's root. The upstream engine
recomputes its plan at apply time; review again after changing the project.
Installation does not automatically apply any scaffold or register Claude
hooks, commands, or MCP servers. The scan is usable from any harness; upstream
scaffolding is still Claude-specific. Full cross-agent translation is future
work. Generated instructions have not been tested inside live agent sessions.

## Why no custom mise plugin?

Mise's native HTTP backend already handles this archive. A shared mise tool
config and remote task include could later provide a centrally published catalog;
a backend plugin would be useful for dynamic version discovery or registry-wide
resolution. Neither is necessary to test the existing registry's one package.
The existing SkogAI environment plugin is unchanged.

## Verify

Run `bash smoke.sh`. It copies only mise.toml into a fresh /tmp project and
checks native installation, catalog access, upstream version, project diagnosis,
non-writing plan/dry-run, both instruction adapters, overwrite refusal, and
lockfile installation. Test projects are retained for inspection. The smoke test
does not run the mutating full Claude scaffold task. Cached runtimes may be reused.

References:
- https://mise.jdx.dev/dev-tools/backends/http.html
- https://mise.jdx.dev/tasks/task-configuration
- https://mise.jdx.dev/dev-tools/mise-lock.html

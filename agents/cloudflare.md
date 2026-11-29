# AGENTS.md

Operations repository for Cloudflare account `ae931e241550e8326149eeda10ada60d` (`emil@skogsund.se`).
Default `cf` zone is `skogai.se` (set in [.cfrc](.cfrc)). No build step or app runtime lives here — every write command mutates live Cloudflare infrastructure when passed `--apply`.

## Tooling & Interface

`mise.toml` pins:
- `"npm:cf" = "1.0.0-rc.2"` — primary Cloudflare API CLI (pinned explicitly so user-global `cloudflare-cf` 0.15.0 cannot shadow it)
- `wrangler` — used only where `cf` has no equivalent (live log streaming via `workers:tail`)
- `jq` — JSON processing
- `CLOUDFLARE_ACCOUNT_ID = "ae931e241550e8326149eeda10ada60d"` in `[env]` (required because the OAuth login reaches six accounts)

Auth uses the active `cf` OAuth session (`mise run cf:whoami`; run `cf auth login` if expired).

All operations live as executable `#USAGE`-documented scripts under `mise-tasks/` with a shared helper library in [lib/cf.sh](lib/cf.sh):

```sh
mise tasks                      # list all commands
mise run <task> --help          # show exact args, choices, and flags
mise run <task> --json          # machine-readable pure JSON output (also: mise run <task> -- --json)
mise run <task> ...             # mutating tasks dry-run via `cf --dry-run` by default
mise run <task> ... --apply     # execute live mutation
```

### Task Groups

- **Account & audit:** `cf:whoami`, `cf:zones`, `cf:audit`, `cf:uncovered`, `check`
- **Email Routing:** `email:status`, `email:dns`, `email:addresses`, `email:rules`, `email:catchall`, `email:rule-add`, `email:rule-rm`
- **DNS:** `dns:list`, `dns:add`, `dns:edit`, `dns:rm`
- **Tunnels:** `tunnel:list`, `tunnel:show`, `tunnel:dns`, `tunnel:add`, `tunnel:rm`, `tunnel:delete`
- **Zero Trust Access:** `access:apps`, `access:policies`, `access:create`, `access:set-policy`, `access:rm`, `access:policy-rm`, `access:policy-rename`
- **Workers & D1:** `workers:list`, `workers:get`, `workers:secrets`, `workers:tail`, `workers:rm`, `d1:list`, `d1:query`

## Safe Change Workflow

1. **Inspect live state first:** `mise run cf:audit`, `mise run email:status`, `mise run tunnel:show <tunnel>`, `mise run cf:uncovered`. Never rely on stale memory or prose notes.
2. **Dry-run:** run the mutating `mise` task without `--apply`. `cf --dry-run` validates arguments, URL, method, and JSON payload without sending anything.
3. **Review:** confirm right tunnel/zone/hostname/Access policy.
4. **Apply:** re-run the exact command with `--apply`, then verify live state.

### Delete Guards

Delete tasks refuse while the resource is still in use; inspect the reported blockers before overriding:
- `workers:rm` refuses while the Worker has custom domains, Durable Object namespaces, service-binding/queue references, or Email Routing rules (catch-all included) targeting it. `--force` deletes anyway with `--delete-with-references`. Zone Worker routes are **not** checked (`cf` 1.0.0-rc.2 has no route list command).
- `tunnel:delete` lists remote ingress hostnames and `*.cfargotunnel.com` CNAMEs across all zones, and refuses while the tunnel is healthy/degraded or has connections. `--force` cleans up connections first; `--delete-dns` also removes the CNAMEs.
- `access:policy-rm` refuses while any Access app uses the policy (no override). `access:policy-rename` renames in place, keeping the ID and app attachments.

## Working with Raw `cf`

When a one-off operation isn't covered by a `mise` task:
- Always run inside `mise exec -- cf ...` so `npm:cf 1.0.0-rc.2` and `CLOUDFLARE_ACCOUNT_ID` are active.
- Discover commands with `cf cli search "<intent>"` and inspect API payloads with `cf schema <command>`.
- Pass `-q` to suppress banners/prompts when piping stdout JSON to `jq` (spinner frames go to stderr).
- Tunnel config (`cf tunnels config update`) and Access app updates (`cf zero-trust access applications update`) are **full-object PUTs** that overwrite the entire ingress list or policy list — use `tunnel:add` / `tunnel:rm` / `access:set-policy` instead of hand-writing PUTs.
- Use `--page` / `--per-page` on list commands (`workers list` defaults to 10 items per page; `pages list` caps at 10).

## Other Docs

- [access-public.txt](access-public.txt) — hostnames intentionally public without an Access app; `cf:uncovered` hides them (`--all` shows them marked `public`). Add a reason and the decision reference per line.
- [docs/runbook.md](docs/runbook.md) — non-discoverable gotchas (`dash_sso` lockout recovery, Email Routing propagation/loop notes, podman connector pattern).
- Open live-account work is tracked as GitHub issues in the [Clean slate milestone](https://github.com/skogai/cloudflare/milestone/1) (Pangolin `NEWT_SECRET` revocation: `skogai/monorepo#103`). There is no `TODO.md`; file an issue instead.

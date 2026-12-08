# Consumer setup

How a project (for example `jesus-football`, `SHAmen/ui/admin_mfe`) uses Bullseye.

## Why not a `pubspec.yaml` dependency?

Bullseye is an analyzer plugin plus a CLI/MCP binary, not a library the app
imports. `bullseye_plugin` pins `analyzer` and `analysis_server_plugin` exactly,
and every Bullseye package uses `resolution: workspace`, so adding it as a
`dev_dependency` (git or `pubspec_overrides.yaml`) conflicts with consumers'
`build_runner`/`analyzer` constraints. Use a pinned checkout instead.
`pubspec.yaml` git refs and `pubspec_overrides.yaml` still apply to the
packages your app really imports (for example `flutter_mfe`).

## Wrapper (one per consumer)

Commit `tool/build_bullseye.sh`; bump the ref here and nowhere else:

```bash
#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export BULLSEYE_CONSUMER_ROOT="$ROOT"
export BULLSEYE_REF="<commit-sha-or-tag>"   # bump here only
LOCAL="${BULLSEYE_LOCAL:-}"
[[ -z "$LOCAL" && -f "$ROOT/bullseye.local" ]] && LOCAL="$(head -n1 "$ROOT/bullseye.local")"
DIR="${LOCAL:-$ROOT/.dart_tool/bullseye}"
if [[ -z "$LOCAL" ]]; then
  mkdir -p "$DIR"; git -C "$DIR" init -q 2>/dev/null
  git -C "$DIR" remote add origin "${BULLSEYE_REPO:-https://github.com/Milestones-Media-Group-LLC/bullseye.git}" 2>/dev/null || true
  git -C "$DIR" fetch -q --depth 1 origin "$BULLSEYE_REF" && git -C "$DIR" checkout -q --force FETCH_HEAD
fi
exec "$DIR/scripts/consumer-setup.sh" "$@"
```

The pinned ref must contain `scripts/consumer-setup.sh`.

Modes: `--build` (default), `--fetch-only` (analyzer plugin only, used by CI
analyze), `--if-missing`. `BULLSEYE_LOCAL=/path/to/bullseye` uses a sibling
checkout without modifying it. Persist it by putting the path in a gitignored
`bullseye.local` (the Bullseye analogue of `pubspec_overrides.yaml`, which you
still use for `flutter_mfe` and other real pub deps; keep both gitignored).

## Wiring

- `analysis_options.yaml`: plugin `path: .dart_tool/bullseye/packages/bullseye_plugin`
  (relative to the analysis root; never a sibling `../../bullseye`).
- `.gitignore`: `.dart_tool/`, `.bullseye/`, `bullseye.local`, `pubspec_overrides.yaml`.
- `mcp.json`: command `.dart_tool/bullseye/build/bullseye` (MCP subcommand).
- melos/Taskfile: `bullseye:build` runs the wrapper; `bullseye:check` runs the binary.
- Private repo in CI: authenticate git before the wrapper (shared action
  `gitops/actions/bullseye-setup`).
- Scan scope: `bullseye.yaml` (`exclude`, `useGitignore`) and `.bullseyeignore`
  once the pinned ref includes BE-505.

## Bumping

Change `BULLSEYE_REF`, run the wrapper, run `bullseye:check`, commit.

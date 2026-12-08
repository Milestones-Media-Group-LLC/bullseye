#!/usr/bin/env bash
# Canonical Bullseye consumer setup. Consumers pin a ref in a tiny wrapper
# (see docs/consumer-setup.md) that fetches that ref and runs this script.
#
#   consumer-setup.sh [--if-missing | --fetch-only | --build]
#
# Environment:
#   BULLSEYE_CONSUMER_ROOT  consumer workspace root (default: current directory)
#   BULLSEYE_DIR            checkout location (default: <root>/.dart_tool/bullseye)
#   BULLSEYE_LOCAL          use an existing checkout instead (never modified);
#                           or put its path in a gitignored <root>/bullseye.local
#   BULLSEYE_REPO           clone URL (default: the Milestones-Media-Group-LLC repo)
#   BULLSEYE_REF            required unless BULLSEYE_LOCAL is set; commit SHA or tag
set -euo pipefail

MODE="${1:---build}"
case "$MODE" in --if-missing | --fetch-only | --build) ;; *)
  echo "usage: $0 [--if-missing|--fetch-only|--build]" >&2
  exit 2
  ;;
esac

ROOT="$(cd "${BULLSEYE_CONSUMER_ROOT:-$PWD}" && pwd)"
REPO="${BULLSEYE_REPO:-https://github.com/Milestones-Media-Group-LLC/bullseye.git}"
LOCAL="${BULLSEYE_LOCAL:-}"
# Gitignored `bullseye.local` (one path) is the pubspec_overrides.yaml analogue.
if [[ -z "$LOCAL" && -f "$ROOT/bullseye.local" ]]; then
  LOCAL="$(head -n1 "$ROOT/bullseye.local")"
fi
DIR="${LOCAL:-${BULLSEYE_DIR:-$ROOT/.dart_tool/bullseye}}"
BIN="$DIR/build/bullseye"

if [[ "$MODE" == "--if-missing" && -x "$BIN" ]]; then
  echo "Bullseye binary already present at $BIN; skipping rebuild."
  exit 0
fi

if [[ -z "$LOCAL" ]]; then
  : "${BULLSEYE_REF:?BULLSEYE_REF must be set (commit SHA or tag) unless BULLSEYE_LOCAL is used}"
  if [[ ! -d "$DIR/.git" ]]; then
    mkdir -p "$DIR"
    git -C "$DIR" init -q
    git -C "$DIR" remote add origin "$REPO"
  fi
  git -C "$DIR" fetch -q --depth 1 origin "$BULLSEYE_REF"
  git -C "$DIR" checkout -q --force FETCH_HEAD
elif [[ ! -d "$LOCAL/packages/bullseye_plugin" ]]; then
  echo "BULLSEYE_LOCAL=$LOCAL is not a Bullseye checkout" >&2
  exit 1
fi

if [[ "$MODE" == "--fetch-only" ]]; then
  # Resolve only: enough for the analyzer plugin; no native build.
  (cd "$DIR" && dart pub get --enforce-lockfile)
  echo "Bullseye checkout ready at $DIR"
  exit 0
fi

echo "Building Bullseye CLI and MCP server from $DIR..."
(
  cd "$DIR"
  dart pub get --enforce-lockfile
  dart run melos bootstrap
  dart run melos run build
)
if [[ ! -x "$BIN" ]]; then
  echo "Expected Bullseye binary missing or not executable: $BIN" >&2
  exit 1
fi
echo "Built Bullseye CLI at $BIN"

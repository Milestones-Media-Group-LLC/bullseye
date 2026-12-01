#!/usr/bin/env bash
# Create or reuse a PRIVATE GitHub Projects v2 board and import existing issues.
# Requires an authenticated current gh CLI, organization Projects write permission,
# and a token with project scope (gh auth refresh -s project).
set -euo pipefail
owner='Milestones-Media-Group-LLC'
repo="$owner/bullseye"
title='Bullseye — Development Roadmap'
command -v gh >/dev/null || { echo 'Install and authenticate GitHub CLI first.' >&2; exit 1; }
case "${1:-}" in
  ''|--populate-fields|--labels-only) ;;
  *) echo 'Usage: bootstrap-project.sh [--labels-only|--populate-fields]' >&2; exit 2 ;;
esac
# Provision missing labels without altering existing names, colors or assignments.
labels="$(gh label list --repo "$repo" --limit 1000 --json name --jq '.[].name')"
ensure_label() {
  local name="$1" color="$2" description="$3"
  if ! grep -Fxq "$name" <<< "$labels"; then
    gh label create "$name" --repo "$repo" --color "$color" --description "$description"
  fi
}
for agent in chatgpt grok antigravity shared maintainer; do
  ensure_label "agent:$agent" '1D76DB' "Primary workstream: $agent"
done
for reviewer in chatgpt grok antigravity; do
  ensure_label "review:$reviewer" '5319E7' "Independent reviewer: $reviewer"
done
for status in backlog ready in-progress validation review done; do
  ensure_label "status:$status" '0E8A16' "Task workflow: $status"
done
ensure_label 'collaboration:shared' 'C5DEF5' 'Coordinate across workstreams'
if [[ "${1:-}" == '--labels-only' ]]; then exit 0; fi
# Read successfully before attempting creation; do not mistake permission failure for absence.
project="$(gh project list --owner "$owner" --limit 200 --format json --jq '.projects[] | select(.title == "Bullseye — Development Roadmap") | .number')"
if [[ -z "$project" ]]; then
  project="$(gh project create --owner "$owner" --title "$title" --format json --jq '.number')"
  gh project edit "$project" --owner "$owner" --visibility PRIVATE --description 'Bullseye engineering roadmap: shared analysis contract, native analyzer, CLI/MCP, benchmarks and release readiness.'
fi
[[ "$project" =~ ^[0-9]+$ ]] || { echo 'Multiple matching projects or unexpected result; inspect manually.' >&2; exit 1; }
# Never attach private repository issues to an unexpectedly public board.
visibility="$(gh project view "$project" --owner "$owner" --format json --jq '.public')"
[[ "$visibility" == false ]] || { echo 'Cannot confirm project is private. Inspect project visibility before importing.' >&2; exit 1; }
gh project link "$project" --owner "$owner" --repo "$repo"
existing="$(gh project item-list "$project" --owner "$owner" --limit 1000 --format json --jq '.items[] | .content.url // empty')"
for n in {8..36}; do
  url="https://github.com/$repo/issues/$n"
  if ! grep -Fxq "$url" <<< "$existing"; then
    gh project item-add "$project" --owner "$owner" --url "$url"
  fi
done
# Field creation only; don't overwrite existing project field options or statuses.
fields="$(gh project field-list "$project" --owner "$owner" --limit 100 --format json --jq '.fields[].name')"
ensure_field() {
  local name="$1" options="$2"
  if ! grep -Fxq "$name" <<< "$fields"; then
    gh project field-create "$project" --owner "$owner" --name "$name" --data-type SINGLE_SELECT --single-select-options "$options"
  fi
}
ensure_field 'Epic' 'Roadmap,BE-100,BE-200,BE-300,BE-400,BE-500,BE-600,BE-700'
ensure_field 'Priority' 'P0,P1,P2'
ensure_field 'Workstream' 'ChatGPT,Grok,Antigravity,Shared,Maintainer'
ensure_field 'Work Type' 'Roadmap,Epic,Task'
# On a fresh board initialize metadata. On an existing board, opt in explicitly
# to refreshing the planned fields, so existing triage values are preserved.
if [[ "${1:-}" == '--populate-fields' ]]; then
  while IFS='|' read -r number epic priority owner_role kind; do
    url="https://github.com/$repo/issues/$number"
    # Labels are authoritative; do not overwrite a later routing change with historical data.
    primary="$(gh issue view "$number" --repo "$repo" --json labels --jq '.labels[].name | select(startswith("agent:"))')"
    case "$primary" in
      agent:chatgpt) owner_role=ChatGPT;; agent:grok) owner_role=Grok;;
      agent:antigravity) owner_role=Antigravity;; agent:shared) owner_role=Shared;;
      agent:maintainer) owner_role=Maintainer;;
      *) echo "Missing or ambiguous agent label on issue #$number" >&2; exit 1;;
    esac
    for field in Epic Priority Workstream 'Work Type'; do
      case "$field" in
        Epic) value="$epic";; Priority) value="$priority";; Workstream) value="$owner_role";; 'Work Type') value="$kind";;
      esac
      gh project item-edit "$project" --owner "$owner" --url "$url" --field "$field" --value "$value"
    done
  done <<'DATA'
8|Roadmap|P0|Maintainer|Roadmap
9|BE-100|P0|Grok|Epic
10|BE-200|P0|ChatGPT|Epic
11|BE-300|P0|Grok|Epic
12|BE-400|P1|ChatGPT|Epic
13|BE-500|P1|Grok|Epic
14|BE-600|P2|Shared|Epic
15|BE-700|P2|Shared|Epic
16|BE-100|P0|Grok|Task
17|BE-100|P0|Grok|Task
18|BE-200|P0|ChatGPT|Task
19|BE-200|P0|ChatGPT|Task
20|BE-200|P0|ChatGPT|Task
21|BE-200|P0|Grok|Task
22|BE-300|P0|Grok|Task
23|BE-300|P0|Grok|Task
24|BE-300|P0|Grok|Task
25|BE-400|P1|ChatGPT|Task
26|BE-400|P1|ChatGPT|Task
27|BE-400|P1|ChatGPT|Task
28|BE-500|P1|Grok|Task
29|BE-500|P1|Grok|Task
30|BE-500|P1|Grok|Task
31|BE-600|P2|Grok|Task
32|BE-600|P2|Shared|Task
33|BE-600|P2|ChatGPT|Task
34|BE-700|P1|Maintainer|Task
35|BE-700|P2|Grok|Task
36|BE-700|P2|Shared|Task
DATA
fi
printf '\nProject: https://github.com/orgs/%s/projects/%s\n' "$owner" "$project"
printf 'Configure Status options and views in the project UI. Existing issue bodies and status are not changed.\n'
gh project view "$project" --owner "$owner" --format json

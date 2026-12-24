#!/usr/bin/env bash
# Assemble and push Coder templates: each one is _shared/*.tf plus its own
# folder. Not applied by Flux.
#
#   coder login https://coder.gddnet.io
#   export CLAUDE_CODE_OAUTH_TOKEN=...   # optional, from `claude setup-token`
#   ./push.sh              # all templates
#   ./push.sh homeops go   # some
#   ./push.sh --check      # build + `tofu validate` only, push nothing
set -euo pipefail
cd "$(dirname "$0")"
# Git Bash on Windows would rewrite "/icon/x.svg" into a Windows path.
export MSYS2_ARG_CONV_EXCL="/icon/"

declare -A DISPLAY=(
  [homeops]="HomeOps (Kubernetes/Flux)"
  [go]="Go + React"
  [node]="Node / TypeScript"
  [python]="Python"
  [iot]="IoT (ESPHome / PlatformIO / HA)"
  [general]="General (mise)"
)
declare -A ICON=(
  [homeops]="/icon/k8s.png"
  [go]="/icon/go.svg"
  [node]="/icon/nodejs.svg"
  [python]="/icon/python.svg"
  [iot]="/icon/memory.svg"
  [general]="/icon/terminal.svg"
)

check=false
if [ "${1:-}" = "--check" ]; then check=true; shift; fi
templates=("$@")
[ ${#templates[@]} -eq 0 ] && templates=(homeops go node python iot general)

for t in "${templates[@]}"; do
  [ -f "$t/template.tf" ] || { echo "unknown template: $t" >&2; exit 1; }
  build=$(mktemp -d)
  trap 'rm -rf "$build"' EXIT
  cp _shared/*.tf "$t"/* "$build/"

  if $check; then
    echo "== $t"
    (cd "$build" && tofu init -backend=false -input=false >/dev/null && tofu validate)
  else
    args=(templates push "$t" -d "$build" --yes
      --message "push.sh from $(git rev-parse --short HEAD 2>/dev/null || echo local)")
    if [ -n "${CLAUDE_CODE_OAUTH_TOKEN:-}" ]; then
      args+=(--variable "claude_code_oauth_token=$CLAUDE_CODE_OAUTH_TOKEN")
    fi
    coder "${args[@]}"
    coder templates edit "$t" --yes \
      --display-name "${DISPLAY[$t]}" --icon "${ICON[$t]}" >/dev/null
  fi
  rm -rf "$build"
  trap - EXIT
done

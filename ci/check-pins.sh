#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 Jeff Nye, uarchlabs.com
#
# Check every submodule pin in ua-perf:
#   1. every submodule, nested ones included, is checked out at the commit
#      this repo records (so every pin could be fetched);
#   2. each direct submodule's pin is on a branch that is never rewritten,
#      so it stays fetchable:
#        ext/aspenapi  -> main
#        ext/ua-spike  -> a protected patch-stack/* snapshot branch
#                         (ua-spike's main is force-pushed at each rebase)
#
# Usage: ci/check-pins.sh [ua-perf root]      (default: current directory)
# Needs network access to the submodules' remotes.

set -euo pipefail
cd "${1:-.}"

# Submodule path -> branch glob its pin must be reachable from.
# Add a line here when a submodule is added (Sparta, the trace library).
declare -A RULES=(
  [ext/aspenapi]='main'
  [ext/ua-spike]='patch-stack/*'
)

fail=0
err() { echo "error: $*" >&2; fail=1; }

echo "== Submodule status"
status=$(git submodule status --recursive)
echo "$status"
# Prefix '-' = not initialised, '+' = checked out at another commit,
# 'U' = merge conflict.
while IFS= read -r line; do
  case "${line:0:1}" in
    -) err "not checked out: ${line:1}" ;;
    +) err "not at the pinned commit: ${line:1}" ;;
    U) err "merge conflict: ${line:1}" ;;
  esac
done <<<"$status"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo
echo "== Pins are on branches that are never rewritten"
paths=$(git config -f .gitmodules --get-regexp '^submodule\..*\.path$' | awk '{print $2}')
for path in $paths; do
  glob=${RULES[$path]:-}
  if [ -z "$glob" ]; then
    err "$path has no rule in ci/check-pins.sh; add one"
    continue
  fi
  name=$(git config -f .gitmodules --get-regexp '^submodule\..*\.path$' \
         | awk -v p="$path" '$2 == p {print $1}' | sed 's/^submodule\.//; s/\.path$//')
  url=$(git config -f .gitmodules "submodule.$name.url")
  pin=$(git ls-tree HEAD "$path" | awk '{print $3}')

  # Commits and trees only: enough for ancestry, small even for Spike.
  repo="$tmp/$name.git"
  git init -q --bare "$repo"
  git -C "$repo" fetch -q --filter=blob:none "$url" \
      "+refs/heads/$glob:refs/heads/$glob"

  found=""
  for ref in $(git -C "$repo" for-each-ref --format='%(refname:short)' "refs/heads/$glob"); do
    if git -C "$repo" merge-base --is-ancestor "$pin" "$ref" 2>/dev/null; then
      found=$ref
      break
    fi
  done
  if [ -n "$found" ]; then
    echo "ok: $path ${pin:0:12} is on $found"
  else
    err "$path ${pin:0:12} is not on any '$glob' branch of $url"
  fi
done

exit $fail

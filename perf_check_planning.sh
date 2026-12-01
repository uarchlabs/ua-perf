#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 Jeff Nye, uarchlabs.com
#
# Compare ua-perf planning files against the delivered versions.
# Derived from pacino's check_planning.sh, with ua-perf's file list.
# Baseline: ua-perf e1563ac, perf session 001 (2026-11-27): the files
# in planning/, plus CLAUDE.md at the repo root. Handoffs in
# pa_handoffs/ are reference documents, never edited, and are not
# checked.
# Usage: ./perf_check_planning.sh [-v|--verbose] [root]
#   root     the repo root, the directory that contains planning/;
#            default the current directory.
#   -v       list every file, MATCH lines included. Without it only the
#            DIFFER, MISSING and BADLOC lines are listed. The summary
#            line is printed either way.
# Exit status: 0 if every file matches, 1 otherwise.

VERBOSE=0
ROOT=""
for arg in "$@"; do
  case "$arg" in
    -v|--verbose) VERBOSE=1 ;;
    -h|--help)    sed -n '/^# Usage:/,/^# Exit status:/s/^# \{0,1\}//p' "$0"
                  exit 0 ;;
    -*)           printf 'perf_check_planning.sh: unknown option %s\n' "$arg" >&2
                  exit 2 ;;
    *)            if [[ -n "$ROOT" ]]; then
                    printf 'perf_check_planning.sh: more than one root\n' >&2
                    exit 2
                  fi
                  ROOT="$arg" ;;
  esac
done
ROOT="${ROOT:-.}"

PLAN="planning"
UNKN="."

# One file per line: <location> <file> <md5 prefix, 12 chars>
# <location> is one of PLAN UNKN. Blank lines and # are ignored.
read -r -d '' FILES <<'EOF'
PLAN  ANTIPATTERNS.md                   ed9e2aa7cb61
PLAN  CLOSED_TECH_DEBT.md               1b48adf81ffc
PLAN  PA_PROJECT_INSTRUCTIONS.md        86a789a37534
PLAN  PROJECT_CORE.md                   40423ffe08da
PLAN  PROJECT_STATUS.md                 cc7ce89d66cb
PLAN  uarchlabs_perf_model_POR_deprecated.md 077732048cb0
PLAN  ua_perf_roadmap.md                62786a268caf
UNKN  CLAUDE.md                         bc1130e1ff91
EOF

match=0; differ=0; missing=0; bad=0; total=0

while read -r loc file want; do
  [[ -z "$loc" || "$loc" == \#* ]] && continue
  total=$((total + 1))

  case "$loc" in
    PLAN|UNKN) rel="${!loc}/$file" ;;
    *) printf 'BADLOC   %s  (location "%s")\n' "$file" "$loc"
       bad=$((bad + 1)); continue ;;
  esac
  rel="${rel#./}"
  path="$ROOT/$rel"

  if [[ ! -f "$path" ]]; then
    printf 'MISSING  %s\n' "$rel"
    missing=$((missing + 1))
    continue
  fi
  got=$(md5sum "$path" | cut -c1-12)
  if [[ "$got" == "$want" ]]; then
    [[ $VERBOSE -eq 1 ]] && printf 'MATCH    %s\n' "$rel"
    match=$((match + 1))
  else
    printf 'DIFFER   %s  (got %s, want %s)\n' "$rel" "$got" "$want"
    differ=$((differ + 1))
  fi
done <<< "$FILES"

# A blank line before the summary only when lines were listed above it.
[[ $VERBOSE -eq 1 || $((differ + missing + bad)) -gt 0 ]] && echo
printf '%d match, %d differ, %d missing, %d bad location, of %d\n' \
  "$match" "$differ" "$missing" "$bad" "$total"

[[ $differ -eq 0 && $missing -eq 0 && $bad -eq 0 ]]

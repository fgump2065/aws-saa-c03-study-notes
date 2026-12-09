#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh" "${1:?Supply the environment file}"
mode="${2:?Expected pause or resume}"
state="${3:?Supply a state filename under evidence/}"
case "$mode" in pause|resume) ;; *) echo 'Expected pause or resume.' >&2; exit 1;; esac
approve "$mode the ECS services in $STACK_PREFIX"
if [[ -x .venv/Scripts/python.exe ]]; then python_bin=.venv/Scripts/python.exe; else python_bin=python; fi
"$python_bin" infrastructure/cloudformation/scripts/capacity.py "$mode" "$state"

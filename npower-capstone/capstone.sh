#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

base=infrastructure/cloudformation
config="${CAPSTONE_CONFIG:-$base/parameters/personal.env}"
config_name="$(basename "$config" .env)"
pause_state="${CAPSTONE_PAUSE_STATE:-evidence/$config_name/paused-capacity.json}"

usage() {
    echo "Usage: bash capstone.sh {setup|snapshot|pipeline|verify|pause|resume|cleanup}"
}

case "${1:-}" in
    setup|snapshot|pipeline|verify|pause|resume|cleanup) ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

if [[ ! -f "$config" ]]; then
    printf 'Configuration file not found: %s\nSee README.md for personal AWS setup.\n' "$config" >&2
    exit 1
fi

case "$1" in
    setup) bash "$base/scripts/setup.sh" "$config" ;;
    snapshot)
        mkdir -p evidence
        bash "$base/scripts/lifecycle.sh" "$config" snapshot evidence/before.json ;;
    pipeline) bash "$base/scripts/deploy.sh" "$config" cicd yes ;;
    verify) bash "$base/scripts/lifecycle.sh" "$config" verify evidence/before.json ;;
    pause|resume) bash "$base/scripts/capacity.sh" "$config" "$1" "$pause_state" ;;
    cleanup)
        mkdir -p evidence
        bash "$base/scripts/lifecycle.sh" "$config" cleanup evidence/cleanup.json ;;
esac

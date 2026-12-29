#!/bin/sh
# Wraps Blood compiler queries against the pinned toolchain and shared store cache.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

. "$ROOT/scripts/toolchain.sh"
ensure_blood

DB="${BLOOD_DB:-$ROOT/.blood/store}"
b() { "$BLOOD" --db "$DB" "$@"; }

verb="${1:-help}"
if [ "$#" -gt 0 ]; then shift; fi

case "$verb" in
    dead) b lint --dead --entry vein.main panel main "$@" ;;
    callers) b show --callers "$@" ;;
    show) b show "$@" ;;
    tests) b test --list "$@" ;;
    test) b test "$@" ;;
    lint)
        if [ "$#" -eq 0 ]; then
            b lint panel main dev
        else
            b lint "$@"
        fi
        ;;
    status)
        b --version
        b map --deps "$@"
        ;;
    pkg) "$BLOOD" pkg "$@" ;;
    -h|--help|help) b --help ;;
    *) b "$verb" "$@" ;;
esac

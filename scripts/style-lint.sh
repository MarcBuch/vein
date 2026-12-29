#!/usr/bin/env bash
# Style lint: fast house rules for Vein source files and scripts.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

STATUS=0
VIOLATIONS=0

fail() { # <file> <line> <message>
    printf 'style-lint: %s:%s: %s\n' "$1" "$2" "$3" >&2
    STATUS=1
    VIOLATIONS=$((VIOLATIONS + 1))
}

BLOOD_FILES=()
while IFS= read -r f; do
    BLOOD_FILES+=("$f")
done < <(find panel main dev -name '*.blood' -type f | sort)

NATIVE_FILES=()
while IFS= read -r f; do
    NATIVE_FILES+=("$f")
done < <(find main/native -type f \( -name '*.m' -o -name '*.c' -o -name '*.h' \) 2>/dev/null | sort)

ALL_SOURCES=("${BLOOD_FILES[@]}" "${NATIVE_FILES[@]}")
CHECKED=${#ALL_SOURCES[@]}

# 1. Keep every source file at most 800 lines.
while read -r lines f; do
    [ "$f" = "total" ] && continue
    if [ "$lines" -gt 800 ]; then
        fail "$f" 801 "$lines lines; split the file (max 800)"
    fi
done <<< "$(wc -l "${ALL_SOURCES[@]}")"

# Scan non-test .blood files with an extended regex.
scan_prod() { # <extended-regex> <message>
    local hits file line rest
    hits=$(grep -nE "$1" "${BLOOD_FILES[@]}" 2>/dev/null) || return 0
    while IFS= read -r hit; do
        [ -n "$hit" ] || continue
        file=${hit%%:*}
        rest=${hit#*:}
        line=${rest%%:*}
        case "$file" in
            *_tests.blood) continue ;;
        esac
        fail "$file" "$line" "$2"
    done <<< "$hits"
}

# 2. Explicit error types in catch arms (no wildcard catch-all).
scan_prod 'catch \{[[:space:]]*_[[:space:]]*=>' "wildcard catch-all; name the expected failure type"

# 3. No magic decimal keycodes or ASCII byte/range literals.
scan_prod 'key == [0-9]+u32' "magic decimal keycode; compare to a char literal"
scan_prod '>= (48|65|97)(u8)? &&' "raw ASCII range; use std.text.is_ascii_* or a char literal"
scan_prod '\.byte\([^)]*\) == (9|10|13|3[2-9]|[4-9][0-9]|1[01][0-9]|12[0-6])(u8)?([^0-9]|$)' "magic decimal ASCII byte; compare to a char literal"

# 4. No std.perf.now_ns() outside tests.
scan_prod 'std\.perf\.now_ns' "use std.sys.Clock.now() instead of std.perf.now_ns() in production code"

# 5. Keep repo tooling in POSIX sh / Blood (no Python in scripts/).
while IFS= read -r pyf; do
    [ -n "$pyf" ] || continue
    fail "$pyf" 1 "Python file forbidden; write repo tooling in POSIX sh or Blood"
done < <(find scripts -name '*.py' -type f 2>/dev/null | sort)

for shf in scripts/*.sh; do
    [ -f "$shf" ] || continue
    [ "$shf" = "scripts/style-lint.sh" ] && continue
    while IFS= read -r hit; do
        [ -n "$hit" ] || continue
        line=${hit%%:*}
        fail "$shf" "$line" "python3 call forbidden in scripts/*.sh; use POSIX sh or Blood"
    done <<< "$(grep -nE '(^|[^[:alnum:]_])python3([^[:alnum:]_]|$)' "$shf" 2>/dev/null)"
done

if [ "$STATUS" -ne 0 ]; then
    echo "style-lint: ${VIOLATIONS} violations in ${CHECKED} files" >&2
else
    echo "style-lint: ${CHECKED} files checked, 0 violations"
fi
exit "$STATUS"

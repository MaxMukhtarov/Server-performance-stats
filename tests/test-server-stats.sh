#!/usr/bin/env bash

set -u

SCRIPT="./server-stats.sh"

PASS=0
FAIL=0

assert_success() {
    local description="$1"
    shift

    if "$@" >/dev/null 2>&1; then
        echo "PASS: $description"
        ((PASS++))
    else
        echo "FAIL: $description"
        ((FAIL++))
    fi
}

assert_contains() {
    local description="$1"
    local expected="$2"
    shift 2

    local output

    output=$("$@" 2>&1)

    if grep -q "$expected" <<< "$output"; then
        echo "PASS: $description"
        ((PASS++))
    else
        echo "FAIL: $description"
        echo "Expected: $expected"
        ((FAIL++))
    fi
}

echo "Running server-stats tests..."
echo

assert_success \
    "Script executes" \
    "$SCRIPT"

assert_contains \
    "Help works" \
    "Usage:" \
    "$SCRIPT" --help

assert_contains \
    "Version works" \
    "Server Stats" \
    "$SCRIPT" --version

assert_contains \
    "CPU option works" \
    "CPU" \
    "$SCRIPT" --cpu

assert_contains \
    "Memory option works" \
    "MEMORY" \
    "$SCRIPT" --memory

assert_contains \
    "Disk option works" \
    "DISK" \
    "$SCRIPT" --disk

assert_contains \
    "Process option works" \
    "PROCESSES" \
    "$SCRIPT" --processes

assert_contains \
    "System option works" \
    "SYSTEM" \
    "$SCRIPT" --system

assert_contains \
    "Multiple flags work" \
    "MEMORY" \
    "$SCRIPT" --cpu --memory --disk

assert_contains \
    "JSON output works" \
    '"cpu"' \
    "$SCRIPT" --json

echo
echo "========================================"
echo "Tests completed"
echo "Passed: $PASS"
echo "Failed: $FAIL"
echo "========================================"

if (( FAIL > 0 )); then
    exit 1
fi

exit 0
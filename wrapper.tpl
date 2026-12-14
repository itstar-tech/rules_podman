#!/usr/bin/env bash
set -euo pipefail

if [[ -n "${RUNFILES_DIR:-}" ]]; then
    RUNFILES="$RUNFILES_DIR"
elif [[ -n "${RUNFILES:-}" ]]; then
    RUNFILES="$RUNFILES"
else
    RUNFILES="${BASH_SOURCE[0]}.runfiles"
fi

if [[ -d "$RUNFILES/{workspace}" ]]; then
    BASE_DIR="$RUNFILES/{workspace}"
elif [[ -d "$RUNFILES/_main" ]]; then
    BASE_DIR="$RUNFILES/_main"
else
    BASE_DIR="$RUNFILES"
fi

export CONTAINERS_HELPER_BINARY_DIR="$BASE_DIR"

exec "$BASE_DIR/{path}" "$@"

#!/usr/bin/env bash
set -euo pipefail
echo "loader invoked with DOCKER=${DOCKER:-}" >> "${MOCK_LOG:?}"

#!/usr/bin/env bash
set -euo pipefail

DB_RUN="$1"
DB_STOP="$2"
DB_LOGS="$3"
DB_BASH="$4"
APP_LOADER="$5"
KUBE_PLAY="$6"
KUBE_DOWN="$7"
FAKE_WRAPPER="$8"
INIT_SQL="$9"
MANIFEST_YAML="${10}"
FAKE_LOADER="${11}"
FAKE_BIN="${12}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

RF="$TMP_DIR/runfiles"
mkdir -p "$RF/_main/tests"

MOCK_PODMAN="$RF/_main/tests/mock_podman_placeholder.sh"
cat > "$MOCK_PODMAN" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
echo "podman $*" >> "${MOCK_LOG:?}"
case "${1:-}" in
    ps)
        if [[ "${MOCK_STATE:-missing}" == "running" ]] && [[ "$*" != *"status=exited"* ]]; then
            echo "deadbeef1234"
        elif [[ "${MOCK_STATE:-missing}" == "stopped" ]] && [[ "$*" == *"status=exited"* ]]; then
            echo "deadbeef1234"
        elif [[ "${MOCK_STATE:-missing}" == "stopped" ]] && [[ "$*" == *"-a"* ]]; then
            echo "deadbeef1234"
        fi
        ;;
    *)
        ;;
esac
MOCK
chmod +x "$MOCK_PODMAN"

cp "$INIT_SQL" "$RF/_main/tests/init.sql"
cp "$MANIFEST_YAML" "$RF/_main/tests/manifest.yaml"
cp "$FAKE_LOADER" "$RF/_main/tests/fake_loader"
chmod +x "$RF/_main/tests/fake_loader"
cp "$FAKE_BIN" "$RF/_main/tests/fake_bin.sh"
chmod +x "$RF/_main/tests/fake_bin.sh"

export RUNFILES_DIR="$RF"
export MOCK_LOG="$TMP_DIR/mock.log"

# 1. container_run when container is missing -> podman run -d ...
: > "$MOCK_LOG"
MOCK_STATE=missing "$DB_RUN" >/dev/null
grep -Fq 'podman run -d -e POSTGRES_DB=appdb -p 5432:5432 -v ' "$MOCK_LOG"
grep -Fq -- '--name db.run docker.io/library/postgres:16 --max-connections=50' "$MOCK_LOG"

# 2. container_run when container is stopped -> podman start
: > "$MOCK_LOG"
MOCK_STATE=stopped "$DB_RUN" >/dev/null
grep -Fq 'podman start db.run' "$MOCK_LOG"
if grep -Fq 'podman run' "$MOCK_LOG"; then
    echo "FAIL: stopped container should call start, not run" >&2
    exit 1
fi

# 3. container_run when container is already running -> idempotent no-op
: > "$MOCK_LOG"
MOCK_STATE=running "$DB_RUN" >/dev/null
if grep -Eq 'podman (run|start)' "$MOCK_LOG"; then
    echo "FAIL: running container should not call run or start" >&2
    exit 1
fi

# 4. container_run with loader target invokes loader with DOCKER=<podman>
: > "$MOCK_LOG"
MOCK_STATE=missing "$APP_LOADER" >/dev/null
grep -Fq "loader invoked with DOCKER=$MOCK_PODMAN" "$MOCK_LOG"
grep -Fq 'podman run -d --name app_with_loader custom/app:v1' "$MOCK_LOG"

# 5. container_stop / container_logs / container_bash
: > "$MOCK_LOG"
MOCK_STATE=running "$DB_STOP" >/dev/null
grep -Fq 'podman stop db.run' "$MOCK_LOG"

: > "$MOCK_LOG"
MOCK_STATE=stopped "$DB_LOGS" >/dev/null
grep -Fq 'podman logs db.run' "$MOCK_LOG"

: > "$MOCK_LOG"
MOCK_STATE=running "$DB_BASH" >/dev/null
grep -Fq 'podman exec -it db.run bash' "$MOCK_LOG"

# 6. podman_play_kube play and down
: > "$MOCK_LOG"
"$KUBE_PLAY" >/dev/null
grep -Fq "podman play kube --replace $RF/_main/tests/manifest.yaml" "$MOCK_LOG"

: > "$MOCK_LOG"
"$KUBE_DOWN" >/dev/null
grep -Fq "podman play kube --down $RF/_main/tests/manifest.yaml" "$MOCK_LOG"

# 7. podman_wrapper sets CONTAINERS_HELPER_BINARY_DIR and forwards args
WRAPPER_OUT="$("$FAKE_WRAPPER" --version)"
echo "$WRAPPER_OUT" | grep -Fq "CONTAINERS_HELPER_BINARY_DIR=$RF/_main"
echo "$WRAPPER_OUT" | grep -Fq "ARGS=--version"

echo "All mock execution tests passed."

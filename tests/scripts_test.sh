#!/usr/bin/env bash
set -euo pipefail

assert_contains() {
    local file="$1"
    local needle="$2"
    if ! grep -Fq -- "$needle" "$file"; then
        echo "FAIL: expected '$needle' in $file" >&2
        echo "--- file contents ---" >&2
        cat "$file" >&2
        exit 1
    fi
}

assert_not_contains() {
    local file="$1"
    local needle="$2"
    if grep -Fq -- "$needle" "$file"; then
        echo "FAIL: unexpected '$needle' in $file" >&2
        exit 1
    fi
}

assert_valid_script() {
    local file="$1"
    local first_line
    first_line="$(head -n 1 "$file")"
    if [[ "$first_line" != "#!/usr/bin/env bash" ]]; then
        echo "FAIL: $file must start with '#!/usr/bin/env bash' at byte 0, got: '$first_line'" >&2
        exit 1
    fi
    bash -n "$file"
    if grep -Eq '%\{[a-z_]+\}' "$file"; then
        echo "FAIL: unexpanded %{...} placeholder found in $file" >&2
        grep -En '%\{[a-z_]+\}' "$file" >&2
        exit 1
    fi
}

DB_RUN="$1"
DB_STOP="$2"
DB_LOGS="$3"
DB_BASH="$4"
APP_LOADER="$5"
APP_DEFAULT_TAG="$6"
KUBE_PLAY="$7"
KUBE_DOWN="$8"
FAKE_WRAPPER="$9"

for f in "$DB_RUN" "$DB_STOP" "$DB_LOGS" "$DB_BASH" "$APP_LOADER" "$APP_DEFAULT_TAG" "$KUBE_PLAY" "$KUBE_DOWN" "$FAKE_WRAPPER"; do
    assert_valid_script "$f"
done

assert_contains "$DB_RUN" 'PODMAN_BIN=$(resolve_path "tests/mock_podman_placeholder.sh")'
assert_contains "$DB_RUN" 'IMAGE="docker.io/library/postgres:16"'
assert_contains "$DB_RUN" '-p 5432:5432'
assert_contains "$DB_RUN" '-e "POSTGRES_DB=appdb"'
assert_contains "$DB_RUN" 'src="tests/init.sql"'
assert_contains "$DB_RUN" 'dest="/etc/app/init.sql"'
assert_contains "$DB_RUN" 'VOLUME_FLAGS+=("-v" "$resolved:$dest:Z")'
assert_contains "$DB_RUN" '"--max-connections=50"'
assert_contains "$DB_RUN" 'Stop:  bazel run //tests:db.stop'
assert_contains "$DB_RUN" 'Logs:  bazel run //tests:db.logs'
assert_contains "$DB_RUN" 'Shell: bazel run //tests:db.bash'
assert_not_contains "$DB_RUN" '@//tests:'

assert_contains "$DB_STOP" 'name=^/db\.run$'
assert_contains "$DB_STOP" "stop 'db.run'"
assert_contains "$DB_LOGS" 'name=^/db\.run$'
assert_contains "$DB_LOGS" "logs 'db.run'"
assert_contains "$DB_BASH" 'name=^/db\.run$'
assert_contains "$DB_BASH" "exec -it 'db.run' bash"

assert_contains "$APP_LOADER" 'IMAGE="custom/app:v1"'
assert_contains "$APP_LOADER" 'LOADER_BIN=$(resolve_path'

assert_contains "$APP_DEFAULT_TAG" 'IMAGE="app_default_tag:latest"'
assert_contains "$APP_DEFAULT_TAG" 'LOADER_BIN=$(resolve_path'

assert_contains "$KUBE_PLAY" 'CMD="play"'
assert_contains "$KUBE_PLAY" 'manifest.yaml'
assert_contains "$KUBE_DOWN" 'CMD="down"'
assert_contains "$KUBE_DOWN" 'manifest.yaml'

assert_contains "$FAKE_WRAPPER" 'CONTAINERS_HELPER_BINARY_DIR='
assert_contains "$FAKE_WRAPPER" 'fake_bin.sh'
assert_not_contains "$FAKE_WRAPPER" '{workspace}'
assert_not_contains "$FAKE_WRAPPER" '{path}'

echo "All generated script checks passed."

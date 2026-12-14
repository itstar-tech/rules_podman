# rules_podman

Bazel rules and bzlmod toolchain for [Podman](https://podman.io). Download pinned Podman binaries through Bazel and run containers or Kubernetes manifests from your workspace without installing Podman globally.

## Features

- **Bazel-managed binaries**: Downloads SHA-256-verified Podman (`v5.5.2`) and helper binaries (`gvproxy`, `vfkit` on macOS) for the host platform through bzlmod. macOS and Windows use official `containers/podman` remote releases (`version`, default `v5.5.2`); Linux uses the third-party `mgoltzsche/podman-static` static build (`linux_static_version`, default `v5.5.2`).
- **Container lifecycle rules**: Idempotent `podman_container` and `container_run` rules with `.stop`, `.logs`, and `.bash` helper targets, plus optional `oci_load` integration.
- **Kubernetes pods**: `podman_play_kube` macro generating deploy (`:target`) and teardown (`:target.down`) executables.
- **Developer shell integration**: Works with [`bazel_env.bzl`](https://github.com/buildbuddy-io/bazel_env.bzl) to put `podman` on your `PATH`.

## Quickstart (bzlmod)

`rules_podman` is not published to the Bazel Central Registry (BCR) yet. Add it to your `MODULE.bazel` with `git_override`:

```starlark
bazel_dep(name = "rules_podman", version = "0.1.0")
git_override(
    module_name = "rules_podman",
    commit = "<commit>",
    remote = "https://github.com/itstar-tech/rules_podman.git",
)

podman = use_extension("@rules_podman//:extensions.bzl", "podman")
use_repo(podman, "podman")
```

To customize versions, URLs, or SHA-256 checksums, declare a `podman.toolchain` tag in your root `MODULE.bazel` (provide `*_sha256_override` entries when overriding versions or URLs so downloads stay verified and reproducible):

```starlark
podman = use_extension("@rules_podman//:extensions.bzl", "podman")
podman.toolchain(
    name = "podman",
    version = "v5.5.2",
    linux_static_version = "v5.5.2",
    gvproxy_version = "v0.7.3",
    vfkit_version = "v0.6.1",
)
use_repo(podman, "podman")
```

`rules_podman` registers its default host toolchain automatically (`@rules_podman//:podman_toolchain`).

### First-Time Setup

**Linux:** No VM setup is required. Podman runs natively.

**macOS & Windows:** Podman requires a Linux VM (`podman machine`). Run once:

```bash
bazel run @podman//:setup
bazel run @podman//:podman -- machine init
bazel run @podman//:podman -- machine start
```

Verify the toolchain:

```bash
bazel run @podman//:podman -- info
```

## Usage

### Run Podman directly

```bash
bazel run @podman//:podman -- run --rm docker.io/library/alpine echo "Hello from Podman"
bazel run @podman//:podman -- ps -a
```

### Container lifecycle (`podman_container`)

`podman_container` creates the runnable target along with `.stop`, `.logs`, and `.bash` companion targets:

```starlark
load("@rules_podman//:defs.bzl", "podman_container")

podman_container(
    name = "postgres",
    image = "docker.io/library/postgres:16",
    ports = {"5432": "5432"},
    env = {
        "POSTGRES_PASSWORD": "mysecretpassword",
        "POSTGRES_DB": "mydb",
    },
    volumes = {
        ":init.sql": "/docker-entrypoint-initdb.d/init.sql",
    },
)
```

Commands:

- Start: `bazel run //:postgres`
- Stop: `bazel run //:postgres.stop`
- Logs: `bazel run //:postgres.logs`
- Shell: `bazel run //:postgres.bash`

You can also pass an `oci_load` target label to `image` (with optional `tag = "my-app:latest"`) to load a Bazel-built OCI image before starting the container, or load `container_run`, `container_stop`, `container_logs`, and `container_bash` individually from `@rules_podman//:defs.bzl` or `@rules_podman//:container.bzl`.

### Kubernetes manifests (`podman_play_kube`)

Deploy a Kubernetes YAML or JSON manifest with `podman play kube`:

```starlark
load("@rules_podman//:defs.bzl", "podman_play_kube")

podman_play_kube(
    name = "app",
    manifest = "deployment.yaml",
)
```

Commands:

- Deploy: `bazel run //:app`
- Teardown: `bazel run //:app.down`

## Shell Integration with `bazel_env`

Expose the Bazel-managed `podman` binary on your `PATH` via [`bazel_env.bzl`](https://github.com/buildbuddy-io/bazel_env.bzl):

```starlark
# MODULE.bazel
bazel_dep(name = "bazel_env.bzl", version = "0.3.0")
```

```starlark
# BUILD.bazel
load("@bazel_env.bzl", "bazel_env")

bazel_env(
    name = "bazel_env",
    tools = {
        "podman": "@podman//:podman",
    },
)
```

Then run `bazel run //:bazel_env` and follow its `direnv` instructions.

## Bazel Compatibility

- **Bazel 8** (pinned in `.bazelversion`): CI runs `bazel test --lockfile_mode=error -- //...` (rules, mock execution, and stardoc drift checks) on Linux and macOS.
- **Bazel 9**: CI runs `bazel test --lockfile_mode=off -- //tests/...` on Linux (the committed `MODULE.bazel.lock` targets Bazel 8).

## Reference Documentation

- [Container Rules](docs/container.md)
- [Kubernetes Rules](docs/kube.md)

Regenerate generated docs with `bazel run //docs:update_docs`.

## License

Apache License 2.0. See [LICENSE](LICENSE).

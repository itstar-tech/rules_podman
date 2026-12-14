"""Public rules, macros, and providers exported by `rules_podman`."""

load(
    "//:container.bzl",
    _container_bash = "container_bash",
    _container_logs = "container_logs",
    _container_run = "container_run",
    _container_stop = "container_stop",
)
load("//:kube.bzl", _podman_play_kube = "podman_play_kube")
load("//:toolchain.bzl", _PodmanInfo = "PodmanInfo", _podman_toolchain_rule = "podman_toolchain_rule")

PodmanInfo = _PodmanInfo
podman_toolchain_rule = _podman_toolchain_rule
container_run = _container_run
container_stop = _container_stop
container_logs = _container_logs
container_bash = _container_bash
podman_play_kube = _podman_play_kube

def podman_container(name, image, ports = {}, env = {}, volumes = {}, tag = None, **kwargs):
    """Run a container and generate stop, logs, and bash helper targets.

    Generates four executable targets:
      * `:{name}` starts (or creates) the container.
      * `:{base}.stop` stops the container.
      * `:{base}.logs` prints container logs.
      * `:{base}.bash` opens an interactive bash shell in the container.

    If `name` ends with `.run`, `{base}` strips the `.run` suffix.

    Args:
        name: Target and container name.
        image: Container image reference (e.g. `'docker.io/library/postgres:16'`)
            or Label of an executable `oci_load` target.
        ports: Map of host ports to container ports, e.g. `{"5432": "5432"}`.
        env: Environment variables to pass to the container.
        volumes: Map of Bazel file targets to container mount paths.
        tag: Optional image tag to run when `image` is a loader target.
        **kwargs: Additional attributes forwarded to `container_run`
            (such as `command`, `visibility`, `tags`).
    """
    container_run(
        name = name,
        loader = image,
        tag = tag,
        ports = ports,
        env = env,
        volumes = volumes,
        **kwargs
    )

    base_name = name[:-4] if name.endswith(".run") else name

    common_kwargs = {}
    for attr_name in ("visibility", "tags", "testonly"):
        if attr_name in kwargs:
            common_kwargs[attr_name] = kwargs[attr_name]

    container_stop(
        name = base_name + ".stop",
        container_name = name,
        **common_kwargs
    )

    container_logs(
        name = base_name + ".logs",
        container_name = name,
        **common_kwargs
    )

    container_bash(
        name = base_name + ".bash",
        container_name = name,
        **common_kwargs
    )

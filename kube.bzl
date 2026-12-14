"""Rules and macros for deploying Kubernetes manifests with `podman play kube`."""

_TOOLCHAIN_TYPE = Label("//:podman_toolchain_type")

def _podman_play_kube_impl(ctx):
    toolchain = ctx.toolchains[_TOOLCHAIN_TYPE]
    podman = toolchain.podman_info.executable_file

    manifest = ctx.file.manifest
    command = ctx.attr.command

    executable = ctx.actions.declare_file(ctx.label.name + ".sh")

    ctx.actions.expand_template(
        template = ctx.file._launcher,
        output = executable,
        substitutions = {
            "%{podman_path}": podman.short_path,
            "%{manifest_path}": manifest.short_path,
            "%{command}": command,
        },
        is_executable = True,
    )

    runfiles = ctx.runfiles(files = [podman, manifest])
    return [DefaultInfo(executable = executable, runfiles = runfiles)]

_podman_play_kube = rule(
    implementation = _podman_play_kube_impl,
    doc = "Internal rule backing `podman_play_kube`.",
    attrs = {
        "manifest": attr.label(
            allow_single_file = [".yaml", ".yml", ".json"],
            mandatory = True,
            doc = "Kubernetes YAML or JSON manifest file.",
        ),
        "command": attr.string(
            default = "play",
            values = ["play", "down"],
            doc = "Subcommand action: `play` or `down`.",
        ),
        "_launcher": attr.label(
            default = Label("//:kube_launcher.tpl"),
            allow_single_file = True,
        ),
    },
    toolchains = [_TOOLCHAIN_TYPE],
    executable = True,
)

def podman_play_kube(name, manifest, **kwargs):
    """Deploys a Kubernetes manifest using Podman pods.

    Generates two executable targets:
      * `:{name}` deploys (or replaces) pods from the manifest.
      * `:{name}.down` tears down the pods from the manifest.

    Args:
        name: Target name.
        manifest: Label of the YAML or JSON manifest file.
        **kwargs: Additional attributes forwarded to the underlying rules.
    """
    _podman_play_kube(
        name = name,
        manifest = manifest,
        command = "play",
        **kwargs
    )

    _podman_play_kube(
        name = name + ".down",
        manifest = manifest,
        command = "down",
        **kwargs
    )

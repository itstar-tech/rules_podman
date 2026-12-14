"""Podman toolchain provider and rule."""

PodmanInfo = provider(
    doc = "Information about the Podman toolchain.",
    fields = {
        "executable_file": "File: The podman executable file.",
        "executable_path": "string: The short path to the podman executable.",
    },
)

def _podman_toolchain_impl(ctx):
    if not ctx.files.executable:
        fail("podman_toolchain_rule '{}' requires `executable` to provide at least one file".format(ctx.label.name))
    executable = ctx.files.executable[0]
    return [
        platform_common.ToolchainInfo(
            podman_info = PodmanInfo(
                executable_file = executable,
                executable_path = executable.short_path,
            ),
        ),
    ]

podman_toolchain_rule = rule(
    implementation = _podman_toolchain_impl,
    attrs = {
        "executable": attr.label(
            doc = "The podman executable target.",
            allow_files = True,
            cfg = "exec",
            mandatory = True,
        ),
    },
    provides = [platform_common.ToolchainInfo],
    doc = "Defines a Podman toolchain.",
)

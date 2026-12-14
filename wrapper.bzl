"""Rule for wrapping downloaded Podman and helper binaries."""

def _podman_wrapper_impl(ctx):
    if not ctx.files.binary:
        fail("podman_wrapper '{}' requires `binary` to provide at least one file".format(ctx.label.name))
    podman_binary = ctx.files.binary[0]

    wrapper_script = ctx.actions.declare_file(ctx.label.name)

    workspace = ctx.label.repo_name if ctx.label.repo_name else ctx.workspace_name
    binary_path = podman_binary.short_path

    ctx.actions.expand_template(
        template = ctx.file._wrapper_template,
        output = wrapper_script,
        substitutions = {
            "{workspace}": workspace,
            "{path}": binary_path,
        },
        is_executable = True,
    )

    return [
        DefaultInfo(
            executable = wrapper_script,
            runfiles = ctx.runfiles(files = [podman_binary]),
        ),
    ]

podman_wrapper = rule(
    implementation = _podman_wrapper_impl,
    doc = "Wraps a Podman or helper binary so it resolves helper binaries from Bazel runfiles.",
    attrs = {
        "binary": attr.label(
            doc = "Target providing the binary executable file.",
            allow_files = True,
            mandatory = True,
        ),
        "_wrapper_template": attr.label(
            default = Label("//:wrapper.tpl"),
            allow_single_file = True,
        ),
    },
    executable = True,
)

"""Rules and macros for running and managing Podman containers."""

_TOOLCHAIN_TYPE = Label("//:podman_toolchain_type")
_NAME_FIRST_CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
_NAME_REST_CHARS = _NAME_FIRST_CHARS + "_.-"

def _validate_container_name(name):
    if not name or name[0] not in _NAME_FIRST_CHARS:
        fail("Invalid container name '{}': must match [a-zA-Z0-9][a-zA-Z0-9_.-]*".format(name))
    for i in range(1, len(name)):
        if name[i] not in _NAME_REST_CHARS:
            fail("Invalid container name '{}': must match [a-zA-Z0-9][a-zA-Z0-9_.-]*".format(name))
    return name

def _regex_escape_name(name):
    return name.replace(".", "\\.")

def _shell_quote(value):
    return "'" + value.replace("'", "'\"'\"'") + "'"

def _format_label(label):
    if label.repo_name:
        return "@{}//{}:{}".format(label.repo_name, label.package, label.name)
    return "//{}:{}".format(label.package, label.name)

def _podman_script_header(podman_path):
    return """#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${{RUNFILES_DIR:-}}" ]]; then
    if [[ -d "$0.runfiles" ]]; then
        export RUNFILES_DIR="$0.runfiles"
    else
        echo "ERROR: Cannot find runfiles directory" >&2
        exit 1
    fi
fi

if [[ "{podman_path}" == ../* ]]; then
    CLEAN_PODMAN_PATH="{podman_path}"
    CLEAN_PODMAN_PATH="${{CLEAN_PODMAN_PATH#../}}"
    PODMAN="${{RUNFILES_DIR}}/$CLEAN_PODMAN_PATH"
elif [[ -d "${{RUNFILES_DIR}}/_main" ]]; then
    PODMAN="${{RUNFILES_DIR}}/_main/{podman_path}"
else
    PODMAN="${{RUNFILES_DIR}}/{podman_path}"
fi
""".format(podman_path = podman_path)

def _generate_common_substitutions(ctx, toolchain, label_name):
    env_flags = ""
    if ctx.attr.env:
        for key, value in ctx.attr.env.items():
            val = value.replace("\\", "\\\\").replace("\"", "\\\"")
            env_flags += "-e \"{}={}\" ".format(key, val)

    port_flags = ""
    if ctx.attr.ports:
        for host_port, container_port in ctx.attr.ports.items():
            port_flags += "-p {}:{} ".format(host_port, container_port)

    volume_files = []
    volume_setup_str = ""
    if ctx.attr.volumes:
        for target, dest in ctx.attr.volumes.items():
            for src_file in target.files.to_list():
                volume_files.append(src_file)
                volume_setup_str += """
src="{src}"
dest="{dest}"
resolved=$(resolve_path "$src")
VOLUME_FLAGS+=("-v" "$resolved:$dest:Z")
""".format(src = src_file.short_path, dest = dest)

    cmd_args = ""
    if ctx.attr.command:
        cmd_args = " ".join(["\"{}\"".format(c.replace("\\", "\\\\").replace("\"", "\\\"")) for c in ctx.attr.command])

    if label_name.endswith(".run"):
        base_label = label_name[:-4]
    else:
        base_label = label_name

    return {
        "%{podman_path}": toolchain.podman_info.executable_file.short_path,
        "%{container_name}": ctx.attr.name,
        "%{image}": ctx.attr.image_ref,
        "%{env_flags}": env_flags,
        "%{port_flags}": port_flags,
        "%{volume_setup}": volume_setup_str,
        "%{command_args}": cmd_args,
        "%{label_name}": label_name,
        "%{label_stop}": base_label + ".stop",
        "%{label_logs}": base_label + ".logs",
        "%{label_bash}": base_label + ".bash",
    }, volume_files

def _container_run_impl(ctx):
    _validate_container_name(ctx.attr.name)
    toolchain = ctx.toolchains[_TOOLCHAIN_TYPE]
    label_name = _format_label(ctx.label)

    substitutions, volume_files = _generate_common_substitutions(ctx, toolchain, label_name)

    loader_files = []
    if ctx.attr.loader:
        loader_info = ctx.attr.loader[DefaultInfo]
        loader_bin = loader_info.files_to_run.executable
        if loader_bin == None:
            fail("container_run '{}' loader target '{}' must be executable".format(ctx.label.name, ctx.attr.loader.label))
        loader_files.append(loader_bin)
        runfiles_from_loader = loader_info.default_runfiles

        substitutions["%{loader_block}"] = """
LOADER_BIN=$(resolve_path "{}")
""".format(loader_bin.short_path)
    else:
        substitutions["%{loader_block}"] = ""
        runfiles_from_loader = ctx.runfiles()

    executable = ctx.actions.declare_file(ctx.label.name + ".sh")
    ctx.actions.expand_template(
        template = ctx.file._launcher_template,
        output = executable,
        substitutions = substitutions,
        is_executable = True,
    )

    runfiles = ctx.runfiles(files = [toolchain.podman_info.executable_file] + volume_files + loader_files)
    runfiles = runfiles.merge(runfiles_from_loader)

    return [DefaultInfo(executable = executable, runfiles = runfiles)]

_container_run_rule = rule(
    implementation = _container_run_impl,
    doc = """Runs a container using Podman.

Generates an executable script that loads an optional OCI image, starts an
existing stopped container, or creates and starts a new container using
`podman run`, handling volume mounts from Bazel runfiles.
""",
    attrs = {
        "image_ref": attr.string(
            mandatory = True,
            doc = "Image reference string (e.g. 'localhost/my-image:latest' or 'docker.io/library/postgres:16').",
        ),
        "loader": attr.label(
            executable = True,
            cfg = "target",
            doc = "Optional label of an `oci_load` executable target run before starting the container.",
        ),
        "ports": attr.string_dict(
            doc = "Map of host ports to container ports (e.g. {'8080': '80'}).",
        ),
        "env": attr.string_dict(
            doc = "Map of environment variables to set in the container.",
        ),
        "volumes": attr.label_keyed_string_dict(
            allow_files = True,
            doc = "Map of Bazel file targets to container paths (e.g. {':config.file': '/app/config'}).",
        ),
        "command": attr.string_list(
            doc = "Command arguments to override the image default command.",
        ),
        "_launcher_template": attr.label(
            default = Label("//:launcher.tpl"),
            allow_single_file = True,
            doc = "Template for the launcher script.",
        ),
    },
    toolchains = [_TOOLCHAIN_TYPE],
    executable = True,
)

def container_run(name, loader, tag = None, **kwargs):
    """Macro to run a container with Podman.

    Args:
        name: The name of the target.
        loader: Either a string (remote image reference like `docker.io/library/postgres:16`)
            or a Label / label string (an executable `oci_load` target).
        tag: Optional image tag/reference to run when `loader` is a target.
            Defaults to `{name}:latest`.
        **kwargs: Additional arguments forwarded to the underlying rule
            (`ports`, `env`, `volumes`, `command`, `visibility`, `tags`, etc.).
    """
    is_loader_target = False
    if type(loader) != "string":
        is_loader_target = True
    elif loader.startswith("//") or loader.startswith(":") or loader.startswith("@"):
        is_loader_target = True

    if not is_loader_target:
        _container_run_rule(
            name = name,
            image_ref = loader,
            **kwargs
        )
    else:
        image_ref = tag if tag else (name + ":latest")

        _container_run_rule(
            name = name,
            image_ref = image_ref,
            loader = loader,
            **kwargs
        )

def _container_action_impl(ctx, body_template):
    name = _validate_container_name(ctx.attr.container_name)
    toolchain = ctx.toolchains[_TOOLCHAIN_TYPE]
    podman = toolchain.podman_info.executable_file
    quoted_name = _shell_quote(name)
    filter_name = _regex_escape_name(name)
    executable_content = _podman_script_header(podman.short_path) + body_template.format(
        quoted_name = quoted_name,
        filter_name = filter_name,
        raw_name = name,
    )

    executable = ctx.actions.declare_file(ctx.attr.name + ".sh")
    ctx.actions.write(
        output = executable,
        content = executable_content,
        is_executable = True,
    )

    runfiles = ctx.runfiles(files = [podman])
    return [DefaultInfo(executable = executable, runfiles = runfiles)]

def _container_stop_impl(ctx):
    return _container_action_impl(
        ctx,
        """
if "$PODMAN" ps --filter "name=^/{filter_name}$" --format "{{{{.ID}}}}" | grep -q .; then
    "$PODMAN" stop {quoted_name}
    echo "Container '{raw_name}' stopped."
else
    echo "Container '{raw_name}' is not running."
fi
""",
    )

container_stop = rule(
    implementation = _container_stop_impl,
    doc = "Stop a running Podman container.",
    attrs = {
        "container_name": attr.string(mandatory = True, doc = "Name of the container."),
    },
    toolchains = [_TOOLCHAIN_TYPE],
    executable = True,
)

def _container_logs_impl(ctx):
    return _container_action_impl(
        ctx,
        """
if "$PODMAN" ps -a --filter "name=^/{filter_name}$" --format "{{{{.ID}}}}" | grep -q .; then
    "$PODMAN" logs {quoted_name}
else
    echo "Container '{raw_name}' does not exist."
fi
""",
    )

container_logs = rule(
    implementation = _container_logs_impl,
    doc = "Show logs of a Podman container.",
    attrs = {
        "container_name": attr.string(mandatory = True, doc = "Name of the container."),
    },
    toolchains = [_TOOLCHAIN_TYPE],
    executable = True,
)

def _container_bash_impl(ctx):
    return _container_action_impl(
        ctx,
        """
if "$PODMAN" ps --filter "name=^/{filter_name}$" --format "{{{{.ID}}}}" | grep -q .; then
    "$PODMAN" exec -it {quoted_name} bash
else
    echo "Container '{raw_name}' is not running."
fi
""",
    )

container_bash = rule(
    implementation = _container_bash_impl,
    doc = "Start an interactive bash shell inside a running Podman container.",
    attrs = {
        "container_name": attr.string(mandatory = True, doc = "Name of the container."),
    },
    toolchains = [_TOOLCHAIN_TYPE],
    executable = True,
)

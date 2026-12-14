load("@rules_podman//:wrapper.bzl", "podman_wrapper")
load("@rules_shell//shell:sh_binary.bzl", "sh_binary")

package(default_visibility = ["//visibility:public"])

filegroup(
    name = "podman_binary",
    srcs = glob(
        include = [
            "podman",
            "podman.exe",
            "**/bin/podman",
            "**/bin/podman.exe",
            "**/usr/bin/podman",
            "**/usr/bin/podman.exe",
            "**/usr/local/bin/podman",
            "**/usr/local/bin/podman.exe",
        ],
        allow_empty = True,
    ),
)

filegroup(
    name = "binary_files",
    srcs = glob(
        include = [
            "**/bin/podman*",
            "**/usr/bin/podman*",
            "**/usr/local/bin/podman*",
            "**/bin/*",
            "**/usr/bin/*",
            "**/usr/local/bin/*",
            "**/libexec/**/*",
        ],
        exclude = [
            "**/*.md",
            "**/*.txt",
            "**/*.1",
        ],
        allow_empty = True,
    ),
)

podman_wrapper(
    name = "podman",
    binary = ":podman_binary",
)

podman_wrapper(
    name = "gvproxy",
    binary = "{gvproxy_filename}",
)
{vfkit_wrapper}
sh_binary(
    name = "setup",
    srcs = ["podman_setup.sh"],
    data = [
        ":podman",
        ":gvproxy",{vfkit_data}
    ],
)

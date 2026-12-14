"""Module extension for downloading and configuring Podman toolchains."""

load(
    "//:repo.bzl",
    "DEFAULT_GVPROXY_VERSION",
    "DEFAULT_LINUX_STATIC_VERSION",
    "DEFAULT_PODMAN_VERSION",
    "DEFAULT_VFKIT_VERSION",
    "has_pinned_sha256",
    "podman_repo",
)

def _podman_ext_impl(module_ctx):
    registrations = {}
    root_names = {}

    for mod in module_ctx.modules:
        seen_in_mod = {}
        for engine in mod.tags.toolchain:
            if engine.name in seen_in_mod:
                fail("Duplicate podman.toolchain(name = '{}') in module '{}'".format(engine.name, mod.name))
            seen_in_mod[engine.name] = True

            if engine.name in registrations:
                if mod.is_root:
                    pass
                elif engine.name in root_names:
                    continue
                else:
                    fail("Duplicate podman.toolchain(name = '{}') across modules".format(engine.name))

            if mod.is_root:
                root_names[engine.name] = True

            registrations[engine.name] = {
                "version": engine.version,
                "linux_static_version": engine.linux_static_version,
                "gvproxy_version": engine.gvproxy_version,
                "vfkit_version": engine.vfkit_version,
                "urls_override": engine.urls_override,
                "gvproxy_urls_override": engine.gvproxy_urls_override,
                "vfkit_urls_override": engine.vfkit_urls_override,
                "sha256_override": engine.sha256_override,
                "gvproxy_sha256_override": engine.gvproxy_sha256_override,
                "vfkit_sha256_override": engine.vfkit_sha256_override,
            }

    all_pinned = True
    for name, config in registrations.items():
        if not has_pinned_sha256(config):
            all_pinned = False
        podman_repo(
            name = name,
            version = config["version"],
            linux_static_version = config["linux_static_version"],
            gvproxy_version = config["gvproxy_version"],
            vfkit_version = config["vfkit_version"],
            urls_override = config["urls_override"],
            gvproxy_urls_override = config["gvproxy_urls_override"],
            vfkit_urls_override = config["vfkit_urls_override"],
            sha256_override = config["sha256_override"],
            gvproxy_sha256_override = config["gvproxy_sha256_override"],
            vfkit_sha256_override = config["vfkit_sha256_override"],
        )

    return module_ctx.extension_metadata(reproducible = all_pinned)

_podman_toolchain_tag = tag_class(
    attrs = {
        "name": attr.string(
            doc = "Name of the repository that will contain the Podman binary.",
            mandatory = True,
        ),
        "version": attr.string(
            doc = "Podman version for official containers/podman remote releases (macOS and Windows).",
            default = DEFAULT_PODMAN_VERSION,
        ),
        "linux_static_version": attr.string(
            doc = "Version for the third-party mgoltzsche/podman-static Linux binary release.",
            default = DEFAULT_LINUX_STATIC_VERSION,
        ),
        "gvproxy_version": attr.string(
            doc = "gvproxy version for official release URLs.",
            default = DEFAULT_GVPROXY_VERSION,
        ),
        "vfkit_version": attr.string(
            doc = "vfkit version for official release URLs (macOS only).",
            default = DEFAULT_VFKIT_VERSION,
        ),
        "urls_override": attr.string_dict(
            doc = "URL override per platform. Key: '<os>_<arch>' (e.g., 'linux_amd64').",
            default = {},
        ),
        "gvproxy_urls_override": attr.string_dict(
            doc = "URL override per platform for gvproxy. Key: '<os>_<arch>'.",
            default = {},
        ),
        "vfkit_urls_override": attr.string_dict(
            doc = "URL override per platform for vfkit. Key: '<os>_<arch>'.",
            default = {},
        ),
        "sha256_override": attr.string_dict(
            doc = "SHA-256 override per platform for Podman archive verification. Key: '<os>_<arch>'.",
            default = {},
        ),
        "gvproxy_sha256_override": attr.string_dict(
            doc = "SHA-256 override per platform for gvproxy verification. Key: '<os>_<arch>'.",
            default = {},
        ),
        "vfkit_sha256_override": attr.string_dict(
            doc = "SHA-256 override per platform for vfkit verification. Key: '<os>_<arch>'.",
            default = {},
        ),
    },
)

podman = module_extension(
    implementation = _podman_ext_impl,
    tag_classes = {
        "toolchain": _podman_toolchain_tag,
    },
)

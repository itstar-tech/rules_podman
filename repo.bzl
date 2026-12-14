"""Repository rule that downloads Podman and its helper binaries."""

DEFAULT_PODMAN_VERSION = "v5.5.2"
DEFAULT_LINUX_STATIC_VERSION = "v5.5.2"
DEFAULT_GVPROXY_VERSION = "v0.7.3"
DEFAULT_VFKIT_VERSION = "v0.6.1"

DEFAULT_PODMAN_SHA256 = {
    "linux_amd64": "add16fcc9740fc31c32e59d3de5c9d7a1e76a0338bd02219b3a85f1e99da2f70",
    "linux_arm64": "cb03522c2b17944b5070da8b3e4a345c65db3cffb3f03d074976ca51ef259a2b",
    "darwin_amd64": "77ffabd8a48eef601694c24c7050fd82515651cf681f90538824b0c9e54ca65e",
    "darwin_arm64": "0f18957c62896ddbd4b8adfd25e3918eb93f652df1f93349bf732a567696635b",
    "windows_amd64": "2e63aa82cf0b57305e3b8074cf46c09eab85d04bfa81330697dc07d127b2197a",
    "windows_arm64": "8cc65e4d0f2386990986eac5f085d219c4421adba3ddcbf739c633f04e3a0c9e",
}

DEFAULT_GVPROXY_SHA256 = {
    "darwin_amd64": "a69c0d00d3ae3e295aa5b45ab664ef8c3e2094937d9d63af743c8440d22ead21",
    "darwin_arm64": "a69c0d00d3ae3e295aa5b45ab664ef8c3e2094937d9d63af743c8440d22ead21",
    "windows_amd64": "bd2687b203a2f0dc27169c0c017b64d1408a89e8cd1e11c115cbb2d93f106086",
    "windows_arm64": "bd2687b203a2f0dc27169c0c017b64d1408a89e8cd1e11c115cbb2d93f106086",
    "linux_amd64": "a0532048e2310c1f4b3c438a502fee651b5c3dc4360ff66a29204047145b3d63",
    "linux_arm64": "996c526e4291926129c5a76f8e673c01bde98c1be51457ded3e419605b54c6f8",
}

DEFAULT_VFKIT_SHA256 = {
    "darwin_amd64": "751fb934d8234c0fa0e6558d86010eb36f156a92547f791c5573767af38a2936",
    "darwin_arm64": "751fb934d8234c0fa0e6558d86010eb36f156a92547f791c5573767af38a2936",
}

_ALL_PLATFORMS = (
    "linux_amd64",
    "linux_arm64",
    "darwin_amd64",
    "darwin_arm64",
    "windows_amd64",
    "windows_arm64",
)

_VFKIT_PLATFORMS = (
    "darwin_amd64",
    "darwin_arm64",
)

def _podman_version_for_platform(platform_key, version, linux_static_version):
    if platform_key.startswith("linux_"):
        return linux_static_version, DEFAULT_LINUX_STATIC_VERSION
    return version, DEFAULT_PODMAN_VERSION

def _resolve_sha256(platform_key, version, default_version, url_overrides, sha256_overrides, default_hashes):
    if platform_key in sha256_overrides and sha256_overrides[platform_key]:
        return sha256_overrides[platform_key]
    if platform_key in url_overrides:
        return None
    if version == default_version:
        return default_hashes.get(platform_key)
    return None

def has_pinned_sha256(config):
    """Checks whether every platform asset for a toolchain registration has a SHA-256.

    Args:
        config: Dict of toolchain tag attributes (`version`, `linux_static_version`,
            `gvproxy_version`, `vfkit_version`, `*_urls_override`, and
            `*_sha256_override`).

    Returns:
        True if every downloaded asset has a pinned SHA-256 checksum.
    """
    for p in _ALL_PLATFORMS:
        podman_ver, podman_default = _podman_version_for_platform(
            p,
            config["version"],
            config["linux_static_version"],
        )
        if not _resolve_sha256(
            p,
            podman_ver,
            podman_default,
            config["urls_override"],
            config["sha256_override"],
            DEFAULT_PODMAN_SHA256,
        ):
            return False
        if not _resolve_sha256(
            p,
            config["gvproxy_version"],
            DEFAULT_GVPROXY_VERSION,
            config["gvproxy_urls_override"],
            config["gvproxy_sha256_override"],
            DEFAULT_GVPROXY_SHA256,
        ):
            return False
    for p in _VFKIT_PLATFORMS:
        if not _resolve_sha256(
            p,
            config["vfkit_version"],
            DEFAULT_VFKIT_VERSION,
            config["vfkit_urls_override"],
            config["vfkit_sha256_override"],
            DEFAULT_VFKIT_SHA256,
        ):
            return False
    for p in config["urls_override"]:
        if not config["sha256_override"].get(p):
            return False
    for p in config["gvproxy_urls_override"]:
        if not config["gvproxy_sha256_override"].get(p):
            return False
    for p in config["vfkit_urls_override"]:
        if not config["vfkit_sha256_override"].get(p):
            return False
    return True

def _normalize_os(os_name):
    n = os_name.lower()
    if n == "mac os x" or n == "darwin":
        return "darwin"
    if n.startswith("windows"):
        return "windows"
    return "linux"

def _normalize_arch(arch_name):
    a = arch_name.lower()
    if a in ["x86_64", "amd64"]:
        return "amd64"
    if a in ["aarch64", "arm64"]:
        return "arm64"
    return a

def _default_urls(version, linux_static_version):
    return {
        "linux_amd64": "https://github.com/mgoltzsche/podman-static/releases/download/%s/podman-linux-amd64.tar.gz" % linux_static_version,
        "linux_arm64": "https://github.com/mgoltzsche/podman-static/releases/download/%s/podman-linux-arm64.tar.gz" % linux_static_version,
        "darwin_amd64": "https://github.com/containers/podman/releases/download/%s/podman-remote-release-darwin_amd64.zip" % version,
        "darwin_arm64": "https://github.com/containers/podman/releases/download/%s/podman-remote-release-darwin_arm64.zip" % version,
        "windows_amd64": "https://github.com/containers/podman/releases/download/%s/podman-remote-release-windows_amd64.zip" % version,
        "windows_arm64": "https://github.com/containers/podman/releases/download/%s/podman-remote-release-windows_arm64.zip" % version,
    }

def _gvproxy_urls(gvproxy_version):
    return {
        "darwin_amd64": "https://github.com/containers/gvisor-tap-vsock/releases/download/%s/gvproxy-darwin" % gvproxy_version,
        "darwin_arm64": "https://github.com/containers/gvisor-tap-vsock/releases/download/%s/gvproxy-darwin" % gvproxy_version,
        "windows_amd64": "https://github.com/containers/gvisor-tap-vsock/releases/download/%s/gvproxy-windows.exe" % gvproxy_version,
        "windows_arm64": "https://github.com/containers/gvisor-tap-vsock/releases/download/%s/gvproxy-windows.exe" % gvproxy_version,
        "linux_amd64": "https://github.com/containers/gvisor-tap-vsock/releases/download/%s/gvproxy-linux-amd64" % gvproxy_version,
        "linux_arm64": "https://github.com/containers/gvisor-tap-vsock/releases/download/%s/gvproxy-linux-arm64" % gvproxy_version,
    }

def _vfkit_urls(vfkit_version):
    return {
        "darwin_amd64": "https://github.com/crc-org/vfkit/releases/download/%s/vfkit" % vfkit_version,
        "darwin_arm64": "https://github.com/crc-org/vfkit/releases/download/%s/vfkit" % vfkit_version,
    }

def _detect_platform_key(repo_ctx):
    os_norm = _normalize_os(repo_ctx.os.name)
    arch_norm = _normalize_arch(repo_ctx.os.arch)
    return "{}_{}".format(os_norm, arch_norm)

def _podman_repo_impl(repo_ctx):
    version = repo_ctx.attr.version
    linux_static_version = repo_ctx.attr.linux_static_version
    gvproxy_version = repo_ctx.attr.gvproxy_version
    vfkit_version = repo_ctx.attr.vfkit_version
    urls = _default_urls(version, linux_static_version)
    gvproxy_urls_map = _gvproxy_urls(gvproxy_version)
    vfkit_urls_map = _vfkit_urls(vfkit_version)

    for k, v in repo_ctx.attr.urls_override.items():
        urls[k] = v

    for k, v in repo_ctx.attr.gvproxy_urls_override.items():
        gvproxy_urls_map[k] = v

    for k, v in repo_ctx.attr.vfkit_urls_override.items():
        vfkit_urls_map[k] = v

    platform_key = _detect_platform_key(repo_ctx)
    if platform_key not in urls:
        fail("Unsupported platform or no URL configured for Podman: " + platform_key)
    if platform_key not in gvproxy_urls_map:
        fail("Unsupported platform or no URL configured for gvproxy: " + platform_key)

    url = urls[platform_key]
    gvproxy_url = gvproxy_urls_map[platform_key]
    vfkit_url = vfkit_urls_map.get(platform_key)

    podman_ver, podman_default = _podman_version_for_platform(platform_key, version, linux_static_version)
    sha256 = _resolve_sha256(
        platform_key,
        podman_ver,
        podman_default,
        repo_ctx.attr.urls_override,
        repo_ctx.attr.sha256_override,
        DEFAULT_PODMAN_SHA256,
    )
    gvproxy_sha256 = _resolve_sha256(
        platform_key,
        gvproxy_version,
        DEFAULT_GVPROXY_VERSION,
        repo_ctx.attr.gvproxy_urls_override,
        repo_ctx.attr.gvproxy_sha256_override,
        DEFAULT_GVPROXY_SHA256,
    )
    vfkit_sha256 = _resolve_sha256(
        platform_key,
        vfkit_version,
        DEFAULT_VFKIT_VERSION,
        repo_ctx.attr.vfkit_urls_override,
        repo_ctx.attr.vfkit_sha256_override,
        DEFAULT_VFKIT_SHA256,
    )

    main_canonical_id = "podman-{}-{}".format(podman_ver, platform_key)
    download_kwargs = {
        "url": url,
        "canonical_id": main_canonical_id,
    }
    if sha256:
        download_kwargs["sha256"] = sha256
    repo_ctx.download_and_extract(**download_kwargs)

    gvproxy_filename = "gvproxy.bin.exe" if platform_key.startswith("windows") else "gvproxy.bin"
    gvproxy_canonical_id = "gvproxy-{}-{}".format(gvproxy_version, platform_key)
    gvproxy_kwargs = {
        "url": gvproxy_url,
        "output": gvproxy_filename,
        "executable": True,
        "canonical_id": gvproxy_canonical_id,
    }
    if gvproxy_sha256:
        gvproxy_kwargs["sha256"] = gvproxy_sha256
    repo_ctx.download(**gvproxy_kwargs)

    if vfkit_url:
        vfkit_filename = "vfkit.bin"
        vfkit_canonical_id = "vfkit-{}-{}".format(vfkit_version, platform_key)
        vfkit_kwargs = {
            "url": vfkit_url,
            "output": vfkit_filename,
            "executable": True,
            "canonical_id": vfkit_canonical_id,
        }
        if vfkit_sha256:
            vfkit_kwargs["sha256"] = vfkit_sha256
        repo_ctx.download(**vfkit_kwargs)

    if repo_ctx.path("gvproxy.bin").exists:
        repo_ctx.symlink("gvproxy.bin", "gvproxy")
    if vfkit_url and repo_ctx.path("vfkit.bin").exists:
        repo_ctx.symlink("vfkit.bin", "vfkit")

    repo_ctx.template(
        "podman_setup.sh",
        Label("//:setup.tpl"),
        substitutions = {
            "{helper_dir}": str(repo_ctx.path(".")),
        },
        executable = True,
    )

    vfkit_wrapper = """
podman_wrapper(
    name = "vfkit",
    binary = "vfkit.bin",
)
""" if vfkit_url else ""
    vfkit_data = """
        ":vfkit",""" if vfkit_url else ""

    repo_ctx.template(
        "BUILD.bazel",
        Label("//:BUILD.bazel.tpl"),
        substitutions = {
            "{gvproxy_filename}": gvproxy_filename,
            "{vfkit_wrapper}": vfkit_wrapper,
            "{vfkit_data}": vfkit_data,
        },
    )

podman_repo = repository_rule(
    implementation = _podman_repo_impl,
    doc = "Downloads Podman, gvproxy, and vfkit (macOS) for the host platform.",
    attrs = {
        "version": attr.string(default = DEFAULT_PODMAN_VERSION),
        "linux_static_version": attr.string(default = DEFAULT_LINUX_STATIC_VERSION),
        "gvproxy_version": attr.string(default = DEFAULT_GVPROXY_VERSION),
        "vfkit_version": attr.string(default = DEFAULT_VFKIT_VERSION),
        "urls_override": attr.string_dict(default = {}),
        "gvproxy_urls_override": attr.string_dict(default = {}),
        "vfkit_urls_override": attr.string_dict(default = {}),
        "sha256_override": attr.string_dict(default = {}),
        "gvproxy_sha256_override": attr.string_dict(default = {}),
        "vfkit_sha256_override": attr.string_dict(default = {}),
    },
)

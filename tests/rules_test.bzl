"""Unit and analysis tests for rules_podman rules, macros, and helpers."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts", "unittest")
load("//:defs.bzl", "PodmanInfo")
load(
    "//:repo.bzl",
    "DEFAULT_GVPROXY_VERSION",
    "DEFAULT_LINUX_STATIC_VERSION",
    "DEFAULT_PODMAN_VERSION",
    "DEFAULT_VFKIT_VERSION",
    "has_pinned_sha256",
)

def _toolchain_provider_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    tc = target[platform_common.ToolchainInfo]
    asserts.true(env, hasattr(tc, "podman_info"), "ToolchainInfo must carry podman_info")
    info = tc.podman_info
    asserts.true(env, info.executable_file != None, "executable_file must be set")
    asserts.true(env, len(info.executable_path) > 0, "executable_path must be non-empty")
    return analysistest.end(env)

toolchain_provider_test = analysistest.make(_toolchain_provider_test_impl)

def _expect_failure_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.expect_failure(env, ctx.attr.expected_error)
    return analysistest.end(env)

expect_failure_test = analysistest.make(
    _expect_failure_test_impl,
    expect_failure = True,
    attrs = {
        "expected_error": attr.string(mandatory = True),
    },
)

def _executable_and_runfiles_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    info = target[DefaultInfo]
    asserts.true(env, info.files_to_run.executable != None, "target must produce an executable")
    rf_names = [f.basename for f in info.default_runfiles.files.to_list()]
    for expected in ctx.attr.expected_runfiles:
        asserts.true(
            env,
            expected in rf_names,
            "expected '{}' in runfiles, got {}".format(expected, rf_names),
        )
    return analysistest.end(env)

executable_and_runfiles_test = analysistest.make(
    _executable_and_runfiles_test_impl,
    attrs = {
        "expected_runfiles": attr.string_list(default = []),
    },
)

def _podman_info_exports_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.true(env, PodmanInfo != None, "PodmanInfo must be exported from defs.bzl")
    return analysistest.end(env)

podman_info_exports_test = analysistest.make(_podman_info_exports_test_impl)

def _base_config():
    return {
        "version": DEFAULT_PODMAN_VERSION,
        "linux_static_version": DEFAULT_LINUX_STATIC_VERSION,
        "gvproxy_version": DEFAULT_GVPROXY_VERSION,
        "vfkit_version": DEFAULT_VFKIT_VERSION,
        "urls_override": {},
        "gvproxy_urls_override": {},
        "vfkit_urls_override": {},
        "sha256_override": {},
        "gvproxy_sha256_override": {},
        "vfkit_sha256_override": {},
    }

def _sha256_pinning_test_impl(ctx):
    env = unittest.begin(ctx)

    asserts.true(env, has_pinned_sha256(_base_config()), "default versions must be pinned")

    custom_ver = _base_config()
    custom_ver["version"] = "v5.9.9"
    asserts.false(env, has_pinned_sha256(custom_ver), "unhashed custom darwin/windows version must not be reproducible")

    custom_ver_hashed = _base_config()
    custom_ver_hashed["version"] = "v5.9.9"
    custom_ver_hashed["sha256_override"] = {
        "darwin_amd64": "a" * 64,
        "darwin_arm64": "b" * 64,
        "windows_amd64": "c" * 64,
        "windows_arm64": "d" * 64,
    }
    asserts.true(
        env,
        has_pinned_sha256(custom_ver_hashed),
        "custom version with darwin/windows hashes keeps default linux_static_version hashes",
    )

    custom_linux = _base_config()
    custom_linux["linux_static_version"] = "v5.3.0"
    asserts.false(env, has_pinned_sha256(custom_linux), "unhashed custom linux_static_version must not be reproducible")

    custom_linux_hashed = _base_config()
    custom_linux_hashed["linux_static_version"] = "v5.3.0"
    custom_linux_hashed["sha256_override"] = {
        "linux_amd64": "e" * 64,
        "linux_arm64": "f" * 64,
    }
    asserts.true(
        env,
        has_pinned_sha256(custom_linux_hashed),
        "custom linux_static_version with linux hashes must be reproducible",
    )

    unhashed_url = _base_config()
    unhashed_url["urls_override"] = {"linux_amd64": "https://example.com/podman.tar.gz"}
    asserts.false(env, has_pinned_sha256(unhashed_url), "unhashed urls_override must not be reproducible")

    hashed_url = _base_config()
    hashed_url["urls_override"] = {"linux_amd64": "https://example.com/podman.tar.gz"}
    hashed_url["sha256_override"] = {"linux_amd64": "a" * 64}
    asserts.true(env, has_pinned_sha256(hashed_url), "hashed urls_override must be reproducible")

    return unittest.end(env)

sha256_pinning_test = unittest.make(_sha256_pinning_test_impl)

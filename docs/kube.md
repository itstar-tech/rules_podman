<!-- Generated with Stardoc: http://skydoc.bazel.build -->

Rules and macros for deploying Kubernetes manifests with `podman play kube`.

<a id="podman_play_kube"></a>

## podman_play_kube

<pre>
load("@rules_podman//:kube.bzl", "podman_play_kube")

podman_play_kube(<a href="#podman_play_kube-name">name</a>, <a href="#podman_play_kube-manifest">manifest</a>, <a href="#podman_play_kube-kwargs">**kwargs</a>)
</pre>

Deploys a Kubernetes manifest using Podman pods.

Generates two executable targets:
  * `:{name}` deploys (or replaces) pods from the manifest.
  * `:{name}.down` tears down the pods from the manifest.


**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="podman_play_kube-name"></a>name |  Target name.   |  none |
| <a id="podman_play_kube-manifest"></a>manifest |  Label of the YAML or JSON manifest file.   |  none |
| <a id="podman_play_kube-kwargs"></a>kwargs |  Additional attributes forwarded to the underlying rules.   |  none |



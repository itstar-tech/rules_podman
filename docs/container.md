<!-- Generated with Stardoc: http://skydoc.bazel.build -->

Rules and macros for running and managing Podman containers.

<a id="container_bash"></a>

## container_bash

<pre>
load("@rules_podman//:container.bzl", "container_bash")

container_bash(<a href="#container_bash-name">name</a>, <a href="#container_bash-container_name">container_name</a>)
</pre>

Start an interactive bash shell inside a running Podman container.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="container_bash-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="container_bash-container_name"></a>container_name |  Name of the container.   | String | required |  |


<a id="container_logs"></a>

## container_logs

<pre>
load("@rules_podman//:container.bzl", "container_logs")

container_logs(<a href="#container_logs-name">name</a>, <a href="#container_logs-container_name">container_name</a>)
</pre>

Show logs of a Podman container.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="container_logs-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="container_logs-container_name"></a>container_name |  Name of the container.   | String | required |  |


<a id="container_stop"></a>

## container_stop

<pre>
load("@rules_podman//:container.bzl", "container_stop")

container_stop(<a href="#container_stop-name">name</a>, <a href="#container_stop-container_name">container_name</a>)
</pre>

Stop a running Podman container.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="container_stop-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="container_stop-container_name"></a>container_name |  Name of the container.   | String | required |  |


<a id="container_run"></a>

## container_run

<pre>
load("@rules_podman//:container.bzl", "container_run")

container_run(<a href="#container_run-name">name</a>, <a href="#container_run-loader">loader</a>, <a href="#container_run-tag">tag</a>, <a href="#container_run-kwargs">**kwargs</a>)
</pre>

Macro to run a container with Podman.

**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="container_run-name"></a>name |  The name of the target.   |  none |
| <a id="container_run-loader"></a>loader |  Either a string (remote image reference like `docker.io/library/postgres:16`) or a Label / label string (an executable `oci_load` target).   |  none |
| <a id="container_run-tag"></a>tag |  Optional image tag/reference to run when `loader` is a target. Defaults to `{name}:latest`.   |  `None` |
| <a id="container_run-kwargs"></a>kwargs |  Additional arguments forwarded to the underlying rule (`ports`, `env`, `volumes`, `command`, `visibility`, `tags`, etc.).   |  none |



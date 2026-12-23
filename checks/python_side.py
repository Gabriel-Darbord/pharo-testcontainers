"""Run the table of scenarios with testcontainers-python and write what was seen.

    python python_side.py scenarios.json python.json
"""

import base64
import contextlib
import json
import pathlib
import re
import sys
import tempfile
import time
import urllib.error
import urllib.request
from datetime import timedelta

import docker
import docker.errors
from testcontainers.core.config import testcontainers_config
from testcontainers.core.container import DockerContainer
from testcontainers.core.exceptions import ContainerStartException
from testcontainers.core.network import Network
from testcontainers.core.wait_strategies import (
    CompositeWaitStrategy,
    ExecWaitStrategy,
    HealthcheckWaitStrategy,
    HttpWaitStrategy,
    LogMessageWaitStrategy,
    PortWaitStrategy,
)


def wait_from(description, limit):
    if "http" in description:
        wait = HttpWaitStrategy(description["port"], description["http"]).for_status_code(description.get("status", 200))
    elif "port" in description:
        wait = PortWaitStrategy(description["port"])
    elif "log" in description:
        wait = LogMessageWaitStrategy(re.escape(description["log"]), times=description.get("times", 1))
    elif "regex" in description:
        wait = LogMessageWaitStrategy(re.compile(description["regex"]))
    elif "command" in description:
        wait = ExecWaitStrategy(description["command"])
    else:
        wait = HealthcheckWaitStrategy()
    return wait.with_startup_timeout(timedelta(seconds=limit))


def container_from(description, images, network):
    container = DockerContainer(images[description["image"]])
    if "command" in description:
        container.with_command(description["command"])
    for name, value in description.get("environment", {}).items():
        container.with_env(name, value)
    container.with_exposed_ports(*description.get("ports", []))
    for each in description.get("files", []):
        content = bytes(each["bytes"]) if "bytes" in each else each["text"].encode()
        container.with_copy_into_container(content, each["path"], each.get("mode", 0o644))
    if description.get("network"):
        container.with_network(network).with_network_aliases(description["alias"])
    options = {}
    if "labels" in description:
        options["labels"] = description["labels"]
    if "health" in description:
        options["healthcheck"] = {
            "test": ["CMD-SHELL", description["health"]["command"]],
            "interval": description["health"]["interval"] * 1_000_000,
        }
    container.with_kwargs(**options)
    waits = [wait_from(each, description.get("limit", 60)) for each in description.get("wait", [])]
    if waits:
        container.waiting_for(waits[0] if len(waits) == 1 else CompositeWaitStrategy(*waits))
    return container


def look(step, containers):
    container = containers[step["container"]]
    if "run" in step:
        result = container.exec(step["run"])
        return {"exitCode": result.exit_code, "output": None if step.get("ignoreOutput") else result.output.decode()}
    if "http" in step:
        url = f"http://{container.get_container_host_ip()}:{container.get_exposed_port(step['port'])}{step['http']}"
        try:
            with urllib.request.urlopen(url, timeout=10) as answer:
                return {"status": answer.status, "body": answer.read().decode()}
        except urllib.error.HTTPError as error:
            return {"status": error.code, "body": error.read().decode()}
    if "portOnHost" in step:
        port = container.get_exposed_port(step["portOnHost"])
        return {"isChosenByDocker": int(port) >= 1024 and int(port) != step["portOnHost"]}
    if "file" in step:
        with tempfile.TemporaryDirectory() as directory:
            copy = pathlib.Path(directory) / "copy"
            container.copy_from_container(step["file"], copy)
            return {"bytes": base64.b64encode(copy.read_bytes()).decode()}
    output, errors = container.get_logs()
    return {"output": output.decode(), "errors": errors.decode()}


def kind_of(error):
    if isinstance(error, docker.errors.ImageNotFound):
        return "missing image"
    if isinstance(error, TimeoutError):
        return "out of time"
    if isinstance(error, docker.errors.APIError):
        return "refused by Docker"
    if "reported unhealthy" in str(error):
        return "unhealthy"
    return "stopped early" if "exited" in str(error) else f"other: {type(error).__name__}: {error}"


def play(scenario, images, inspector):
    seen = {"name": scenario["name"], "error": None, "results": [], "inspect": []}
    network = None
    containers = []
    started = time.monotonic()
    try:
        if any(each.get("network") for each in scenario["containers"]):
            network = Network().create()
        for description in scenario["containers"]:
            container = container_from(description, images, network)
            containers.append(container)
            container.start()
        seen["results"] = [look(step, containers) for step in scenario["then"]]
        seen["inspect"] = [inspector.inspect_container(each.get_container_id()) for each in containers]
    except Exception as error:
        text = str(error) + "".join(getattr(error, "__notes__", []))
        limit = scenario["containers"][-1].get("limit", 60)
        seen["error"] = {
            "kind": kind_of(error),
            "showsLog": "it goes wrong" in text or "not yet" in text,
            "beforeTheLimit": time.monotonic() - started < limit * 0.8,
        }
    finally:
        for each in containers:
            with contextlib.suppress(ContainerStartException):
                each.stop()
        if network is not None:
            network.remove()
    return seen


def main(table, output):
    scenarios = json.loads(pathlib.Path(table).read_text())
    seen = []
    # By default it takes a version of Ryuk by its tag, which can change.
    testcontainers_config.ryuk_image = scenarios["ryuk"]
    # The answer depends on the version of the API: ask with the one the Pharo library speaks.
    inspector = docker.from_env(version="1.44").api
    for scenario in scenarios["scenarios"]:
        print(scenario["name"], flush=True)
        seen.append(play(scenario, scenarios["images"], inspector))
    pathlib.Path(output).write_text(json.dumps(seen, indent=1))


main(*sys.argv[1:])

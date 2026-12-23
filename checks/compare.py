"""Compare what both libraries saw, and every field of `docker inspect` of the running containers.

    python compare.py pharo.json python.json

Differences that are explained below are listed with their reason. The exit code
is 1 when there is another one.
"""

import json
import pathlib
import re
import sys

# What Docker chooses anew for each container, so that it says nothing about the library.
CHANGES_EACH_TIME = re.compile(
    r"^(Id|Created|Name|ResolvConfPath|HostnamePath|HostsPath|LogPath"
    r"|State\.(Pid|StartedAt|FinishedAt|Health\.Log.*)"
    r"|GraphDriver\..*|Storage\..*|ExecIDs.*|Config\.Hostname"
    r"|Mounts\.\d+\.(Name|Source)"
    r"|NetworkSettings\.(SandboxID|SandboxKey|EndpointID|Gateway|IPAddress|MacAddress|GlobalIPv6Address|IPv6Gateway)"
    r"|NetworkSettings\.Networks\.[^.]*\.(NetworkID|EndpointID|Gateway|IPAddress|MacAddress|GlobalIPv6Address|IPv6Gateway|DNSNames.*)"
    r"|NetworkSettings\.Ports\..*\.HostPort)$"
)

# Differences by the place in `docker inspect`, with their reason.
EXPLAINED_FIELDS = [
    (r"Config\.Labels\.org\.testcontainers.*", "each library writes its own language, version and session in its labels"),
    (r"Config\.AttachStd(out|err)", "docker-py asks for the streams when it creates a container, but does not read them; the program sees no difference"),
]

# Differences by scenario, with their reason.
EXPLAINED_SCENARIOS = {
    "wait for a port that opens late": "Docker accepts connections on the port of the host before the service listens. Python takes the first connection for the service, so the test starts too early; Pharo looks whether the connection stays open",
    "wait for the same line twice": "Python stores the number of times and does not use it: it goes on after the first line",
    "a container that stops early, waiting for the log": "both say it at once; Python does not show the log",
    "a container that stops early, waiting for a port": "a container that ended has no port any more. Python waits for the port to appear and says that the time is over; Pharo says that the container stopped",
    "a container that stops early, waiting for a command": "Python repeats the command in the stopped container until the time is over; Pharo says at once that the container stopped",
    "a container that stops early, waiting for its health check": "both say it at once; Python says that the container is unhealthy, Pharo that it stopped, with its log",
    "a wait for a port that runs out of time": "nothing listens in the container, but Docker accepts the connection. Python takes that for a success",
}


def flat(value, path=""):
    if isinstance(value, dict) and value:
        for key, each in value.items():
            yield from flat(each, f"{path}.{key}" if path else key)
    elif isinstance(value, list) and value:
        for index, each in enumerate(value):
            yield from flat(each, f"{path}.{index}")
    else:
        yield path, value


def fields_of(inspected):
    """The fields that do not change by themselves. A container is also known by the start of its identifier,
    and the name of a network of a test is chosen by the library."""
    text = json.dumps(inspected).replace(inspected["Id"][:12], "the container")
    for name, network in inspected["NetworkSettings"]["Networks"].items():
        if name != "bridge":
            text = text.replace(name, "the network of the test").replace(network["NetworkID"], "the network of the test")
    inspected = json.loads(text)
    inspected["Config"]["Env"] = sorted(inspected["Config"]["Env"] or [])
    return {path: value for path, value in flat(inspected) if not CHANGES_EACH_TIME.match(path)}


def differences(pharo, python):
    for key in ("error", "results"):
        if pharo[key] != python[key]:
            yield key, pharo[key], python[key]
    for index, (one, other) in enumerate(zip(pharo["inspect"], python["inspect"])):
        one, other = fields_of(one), fields_of(other)
        for path in sorted(one.keys() | other.keys()):
            if one.get(path, "absent") != other.get(path, "absent"):
                yield path, one.get(path, "absent"), other.get(path, "absent")


def reason_for(scenario, place):
    if place in ("error", "results"):
        return EXPLAINED_SCENARIOS.get(scenario)
    return next((reason for pattern, reason in EXPLAINED_FIELDS if re.fullmatch(pattern, place)), None)


def main(pharo, python):
    pharo, python = (json.loads(pathlib.Path(each).read_text()) for each in (pharo, python))
    assert [each["name"] for each in pharo] == [each["name"] for each in python], "not the same table"
    same, explained, unexplained, fields = 0, {}, [], 0
    for one, other in zip(pharo, python):
        found = list(differences(one, other))
        fields += sum(len(fields_of(each)) for each in one["inspect"])
        same += not any(place in ("error", "results") for place, _, _ in found)
        for place, mine, theirs in found:
            reason = reason_for(one["name"], place)
            if reason is None:
                unexplained.append((one["name"], place, mine, theirs))
            else:
                where = one["name"] if place in ("error", "results") else re.sub(r"\.\d+\b", "", place)
                explained.setdefault((where, reason), []).append((mine, theirs))
    print(f"{len(pharo)} scenarios, {same} with the same results; {fields} fields of docker inspect compared.\n")
    for (where, reason), found in explained.items():
        print(f"explained, {len(found)} times: {where}\n    {reason}.\n    Pharo:  {str(found[0][0]):.160}\n    Python: {str(found[0][1]):.160}")
    for scenario, place, mine, theirs in unexplained:
        print(f"NOT EXPLAINED: {scenario}: {place}\n    Pharo:  {str(mine):.300}\n    Python: {str(theirs):.300}")
    return 1 if unexplained else 0


sys.exit(main(*sys.argv[1:]))

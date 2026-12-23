"""Compare what both libraries saw, and every field of `docker inspect` of the running containers.

    python compare.py pharo.json python.json

A difference is explained only when both sides saw exactly what is written below. The
exit code is 1 when there is another one, when something was not looked at, or when both
sides saw an error that the table does not expect.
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

# Differences by the place in `docker inspect`: what Pharo has, what Python has, and why. "absent" is no value.
IDENTIFIER = r"[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}"
OWN_LABELS = "each library writes its own language, version and session in its labels"
EXPLAINED_FIELDS = [
    (r"Config\.Labels\.org\.testcontainers\.lang", "pharo", "python", OWN_LABELS),
    (r"Config\.Labels\.org\.testcontainers\.session-id", IDENTIFIER, IDENTIFIER, OWN_LABELS),
    (r"Config\.Labels\.org\.testcontainers\.version", "absent", r"4\.15\.0", OWN_LABELS),
    (r"HostConfig\.PortBindings\..*\.HostPort", r"\d{5}-\d{5}", "", "Pharo asks for one of some ports that no other program has, Python for any"),
    (r"Config\.AttachStd(out|err)", "False", "True", "docker-py asks for the streams when it creates a container, but does not read them; the program sees no difference"),
]


def went_well(*results):
    return {"error": None, "results": list(results)}


def failed(kind, shows_log, before_the_limit):
    return {"error": {"kind": kind, "showsLog": shows_log, "beforeTheLimit": before_the_limit}, "results": []}


STOPPED = failed("stopped early", True, True)

# Differences by scenario: what Pharo saw, what Python saw, and why.
EXPLAINED_SCENARIOS = {
    "wait for a port that opens late": (
        went_well({"exitCode": 0, "output": "open\n"}),
        went_well({"exitCode": 1, "output": ""}),
        "Docker accepts connections on the port of the host before the service listens. Python takes the first connection for the service, so the test starts too early; Pharo also asks the container what listens in it",
    ),
    "wait for the same line twice": (
        went_well({"output": "ready\nready\n", "errors": ""}),
        went_well({"output": "ready\n", "errors": ""}),
        "Python stores the number of times and does not use it: it goes on after the first line",
    ),
    "a container that stops early, waiting for the log": (
        STOPPED,
        failed("stopped early", False, True),
        "both say it at once; Python does not show the log",
    ),
    "a container that stops early, waiting for a port": (
        STOPPED,
        went_well(),
        "nothing listens in the container, but Docker accepts the connection while it runs. Python takes that for a success, and does not see that it stops; Pharo says that it stopped",
    ),
    "a container that stops early, waiting for a command": (
        STOPPED,
        failed("out of time", True, False),
        "Python repeats the command in the stopped container until the time is over; Pharo says at once that the container stopped",
    ),
    "a container that stops early, waiting for its health check": (
        STOPPED,
        failed("unhealthy", False, True),
        "both say it at once; Python says that the container is unhealthy, Pharo that it stopped, with its log",
    ),
    "a wait for a port that runs out of time": (
        failed("out of time", True, False),
        went_well(),
        "nothing listens in the container, but Docker accepts the connection. Python takes that for a success",
    ),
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


def outcome(seen):
    return {"error": seen["error"], "results": seen["results"]}


def is_expected(scenario, seen):
    """Whether an outcome that both sides saw is the right one. Two sides can also go wrong in the same way, for
    example when Docker cannot download an image."""
    if scenario["name"] in EXPLAINED_SCENARIOS:
        return outcome(seen) == EXPLAINED_SCENARIOS[scenario["name"]][0]
    return seen["error"] == scenario.get("error")


def missing(scenario, seen):
    """What the scenario asks for and nobody looked at. After an error there is nothing to look at."""
    expected = {"results": len(scenario["then"]), "inspect": len(scenario["containers"])}
    for place, count in expected.items():
        count = 0 if seen["error"] else count
        if len(seen[place]) != count:
            yield f"{place}: {len(seen[place])} of {count}"


def field_differences(pharo, python):
    for one, other in zip(pharo["inspect"], python["inspect"]):
        one, other = fields_of(one), fields_of(other)
        for path in sorted(one.keys() | other.keys()):
            mine, theirs = one.get(path, "absent"), other.get(path, "absent")
            if mine != theirs:
                yield path, mine, theirs


def reason_for_field(path, mine, theirs):
    for pattern, ours, others, reason in EXPLAINED_FIELDS:
        if re.fullmatch(pattern, path) and re.fullmatch(ours, str(mine)) and re.fullmatch(others, str(theirs)):
            return reason
    return None


def reason_for_outcome(scenario, mine, theirs):
    ours, others, reason = EXPLAINED_SCENARIOS.get(scenario, (None, None, None))
    return reason if (mine, theirs) == (ours, others) else None


def compare(table, pharo, python):
    """Print what was found, and answer the number of differences without a reason."""
    names = [each["name"] for each in table["scenarios"]]
    for side in (pharo, python):
        if [each["name"] for each in side] != names:
            print("NOT EXPLAINED: a side did not run the whole table")
            return 1
    same, explained, unexplained, fields = 0, {}, [], 0
    for scenario, one, other in zip(table["scenarios"], pharo, python):
        name = scenario["name"]
        for side, seen in (("Pharo", one), ("Python", other)):
            unexplained += [(name, f"{side} did not look at everything", each, "") for each in missing(scenario, seen)]
        found = [(re.sub(r"\.\d+\b", "", path), mine, theirs, reason_for_field(path, mine, theirs))
                 for path, mine, theirs in field_differences(one, other)]
        fields += sum(len(fields_of(each)) for each in one["inspect"])
        if outcome(one) == outcome(other):
            if is_expected(scenario, one):
                same += 1
            else:
                unexplained.append((name, "both saw the same, but not what was expected", outcome(one), outcome(other)))
        else:
            found.append((name, outcome(one), outcome(other), reason_for_outcome(name, outcome(one), outcome(other))))
        for where, mine, theirs, reason in found:
            if reason is None:
                unexplained.append((name, where, mine, theirs))
            else:
                explained.setdefault((where, reason), []).append((mine, theirs))
    print(f"{len(names)} scenarios, {same} with the same results; {fields} fields of docker inspect compared.\n")
    for (where, reason), found in explained.items():
        print(f"explained, {len(found)} times: {where}\n    {reason}.\n    Pharo:  {str(found[0][0]):.160}\n    Python: {str(found[0][1]):.160}")
    for name, where, mine, theirs in unexplained:
        print(f"NOT EXPLAINED: {name}: {where}\n    Pharo:  {str(mine):.300}\n    Python: {str(theirs):.300}")
    return len(unexplained)


def main(pharo, python):
    table = pathlib.Path(__file__).with_name("scenarios.json")
    return 1 if compare(*(json.loads(pathlib.Path(each).read_text()) for each in (table, pharo, python))) else 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))

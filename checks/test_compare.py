"""Test that compare.py finds what is wrong, without Docker.

    python test_compare.py
"""

import contextlib
import io
import json
import pathlib
import unittest

import compare

TABLE = json.loads(pathlib.Path(__file__).with_name("scenarios.json").read_text())
SESSION = "5b553293-967a-427a-89a1-10ee5df308e6"


def container(labels, attached):
    own = {f"org.testcontainers.{name}": value for name, value in labels.items()}
    return {
        "Id": "0123456789abcdef",
        "Config": {"Env": ["A=1"], "Labels": own, "AttachStdout": attached},
        "NetworkSettings": {"Networks": {"bridge": {"NetworkID": "1"}}},
    }


def seen(side, inspected):
    """What a side writes when all is as it should be."""
    result = []
    for scenario in TABLE["scenarios"]:
        explained = compare.EXPLAINED_SCENARIOS.get(scenario["name"])
        error = scenario.get("error")
        outcome = explained[side] if explained else {"error": error, "results": [] if error else [{"exitCode": 0}] * len(scenario["then"])}
        result.append({
            "name": scenario["name"],
            **outcome,
            "inspect": [] if outcome["error"] else [inspected] * len(scenario["containers"]),
        })
    return json.loads(json.dumps(result))  # so that no part is shared


class CompareTest(unittest.TestCase):
    def setUp(self):
        self.pharo = seen(0, container({"lang": "pharo", "session-id": SESSION}, False))
        self.python = seen(1, container({"lang": "python", "session-id": SESSION, "version": "4.15.0"}, True))

    def found(self):
        with contextlib.redirect_stdout(io.StringIO()):
            return compare.compare(TABLE, self.pharo, self.python)

    def scenario(self, side, name):
        return next(each for each in side if each["name"] == name)

    def test_known_differences_are_explained(self):
        self.assertEqual(self.found(), 0)

    def test_container_that_one_side_did_not_inspect(self):
        self.python[0]["inspect"].pop()
        self.assertEqual(self.found(), 1)

    def test_container_that_no_side_inspected(self):
        self.pharo[0]["inspect"].pop()
        self.python[0]["inspect"].pop()
        self.assertEqual(self.found(), 2)

    def test_scenario_that_one_side_did_not_run(self):
        self.python.pop()
        self.assertEqual(self.found(), 1)

    def test_another_error_than_the_explained_one(self):
        other = self.scenario(self.python, "wait for the same line twice")
        other.update(compare.failed("missing image", False, True), inspect=[])
        self.assertEqual(self.found(), 1)

    def test_another_result_than_the_explained_one(self):
        self.scenario(self.pharo, "wait for a port that opens late")["results"][0]["exitCode"] = 2
        self.assertEqual(self.found(), 1)

    def test_same_unexpected_error_on_both_sides(self):
        for side in self.pharo, self.python:
            side[0].update(compare.failed("missing image", False, True), inspect=[])
        self.assertEqual(self.found(), 1)

    def test_same_unexpected_error_in_all_scenarios(self):
        for side in self.pharo, self.python:
            for each in side:
                each.update(compare.failed("missing image", False, True), inspect=[])
        self.assertEqual(self.found(), len(TABLE["scenarios"]) - 1)

    def test_expected_error_that_no_side_saw(self):
        for side in self.pharo, self.python:
            self.scenario(side, "a missing image")["error"] = None
        self.assertGreater(self.found(), 0)

    def test_explained_scenario_that_goes_wrong_in_the_same_way(self):
        for side in self.pharo, self.python:
            self.scenario(side, "wait for the same line twice")["results"][0]["output"] = "ready\n"
        self.assertEqual(self.found(), 1)

    def test_container_without_the_label_of_the_session(self):
        del self.pharo[0]["inspect"][0]["Config"]["Labels"]["org.testcontainers.session-id"]
        self.assertEqual(self.found(), 1)

    def test_field_that_differs(self):
        self.pharo[0]["inspect"][0]["Config"]["Env"] = ["A=2"]
        self.assertEqual(self.found(), 1)


if __name__ == "__main__":
    unittest.main()

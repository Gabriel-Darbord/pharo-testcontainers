"""Run the test suite in two images at the same time.

    python two_at_once.py [--times 10] VM IMAGE

VM is the program of the virtual machine, and IMAGE an image that holds the group
`Checks` of the baseline. Both processes start from the same file and do not save it.
The exit code is 1 when a test does not pass.
"""

import argparse
import re
import subprocess
import sys

CODE = (
    "| result | TCFailurePrinter isEnabled: true. result := TestResult new. "
    "((TestCase allSubclasses select: [ :each | each package name = 'Testcontainers-Tests' and: [ each isAbstract not ] ]) "
    "collect: [ :each | each suite ]) do: [ :each | each run: result ]. "
    "result printString , ' ' , ((result failures asArray , result errors asArray) "
    "collect: [ :each | each printString ]) printString"
)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("vm")
    parser.add_argument("image")
    parser.add_argument("--times", type=int, default=10)
    arguments = parser.parse_args()
    # Pharo writes a file of preferences. Several images that do it first on a new computer disturb each other.
    command = [arguments.vm, "--headless", arguments.image, "--no-default-preferences", "eval", CODE]
    good = True
    for index in range(arguments.times):
        both = [subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, errors="replace") for _ in "12"]
        for name, process in zip("AB", both):
            output, errors = process.communicate()
            found = re.search(r"(\d+) ran, (\d+) passed", output)
            passed = bool(found) and found[1] == found[2] != "0"
            good = good and passed
            print(f"round {index + 1}, image {name}: {output.strip().splitlines()[-1] if passed else output + errors}", flush=True)
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main())

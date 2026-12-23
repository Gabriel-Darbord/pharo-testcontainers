"""End a test in each way it can end, and look at what is left in Docker.

    python nothing_left.py [--times 10] [--at-once 4] VM IMAGE

VM is the program of the virtual machine, and IMAGE an image that holds the group
`Checks` of the baseline. The endings are the methods of TCEndingExample.

Nothing is removed here. What the session created is looked up by its label, and the
volume of its container by the name Docker gave to it, for at most a minute. The exit
code is 1 when something is left, or when a container that was there before changed.

Each ending has a session of its own, so several run at once: most of the time is spent
waiting for Ryuk.
"""

import argparse
import concurrent.futures
import contextlib
import json
import subprocess
import sys
import time

LIMIT = 60
# The image goes on after these, so that only the end of the test can have cleaned up.
IN_ONE_IMAGE = ["passes", "fails", "signalsAnErrorInSetUp", "runsOutOfTime", "isTerminated"]
# The image is gone after these.
ONE_IMAGE_EACH = ["quits", "exitsWithoutQuitting", "isKilled"]


def docker(*arguments):
    done = subprocess.run(["docker", *arguments], capture_output=True, text=True, check=True)
    return done.stdout.split()


def containers():
    """Each running container with the time it was started at, but for those of Testcontainers, which end by themselves."""
    found = {}
    for each in docker("ps", "--quiet", "--no-trunc"):
        done = subprocess.run(["docker", "inspect", each], capture_output=True, text=True)
        if done.returncode == 0:
            details = json.loads(done.stdout)[0]
            if "org.testcontainers" not in (details["Config"]["Labels"] or {}):
                found[each] = (details["Name"], details["State"]["StartedAt"])
    return found


def left(session, container, volume):
    label = f"label=org.testcontainers.session-id={session}"
    found = docker("ps", "--all", "--quiet", "--no-trunc", "--filter", label)
    found += docker("network", "ls", "--quiet", "--filter", label)
    found += docker("volume", "ls", "--quiet", "--filter", label)
    found += [each for each in docker("ps", "--all", "--quiet", "--no-trunc") if each == container]
    found += [each for each in docker("volume", "ls", "--quiet") if each == volume]
    return found


def seconds_until_nothing_is_left(names):
    start = time.monotonic()
    while found := left(*names):
        if time.monotonic() - start > LIMIT:
            print("  LEFT:", *found)
            return None
        time.sleep(0.5)
    return time.monotonic() - start


@contextlib.contextmanager
def image(arguments, code):
    """A process of the image, which does not outlive this script."""
    # Pharo writes a file of preferences. Several images that do it first on a new computer disturb each other.
    command = [arguments.vm, "--headless", arguments.image, "--no-default-preferences", "eval", code]
    process = subprocess.Popen(
        command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True
    )
    try:
        yield process
    finally:
        process.kill()
        process.wait()


class ExampleFailed(Exception):
    pass


def next_line(process, word):
    """The words after `word` in the next line the example says. It then waits for go_on."""
    said = []
    for line in process.stdout:
        said.append(line)
        words = line.split()
        if words and words[0] in ("started", "ended"):
            if words[0] == word:
                return words[1:]
            break
    raise ExampleFailed(f"the example did not say {word!r}, but:\n{''.join(said)}")


def go_on(process):
    process.stdin.write("\n")
    process.stdin.flush()


def started(process, ending):
    selector, *names = next_line(process, "started")
    assert selector == ending
    assert len(left(*names)) == 4, "a container, its network and its volume are there while the test runs"
    return names


def play_in_one_image(arguments, ending):
    with image(arguments, f"TCEndingExample play: #{ending} times: {arguments.times}") as process:
        for _ in range(arguments.times):
            names = started(process, ending)
            go_on(process)
            next_line(process, "ended")
            yield seconds_until_nothing_is_left(names)
            go_on(process)


def play_in_an_image_of_its_own(arguments, ending):
    with image(arguments, f"TCEndingExample playOnce: #{ending}") as process:
        names = started(process, ending)
        if ending == "isKilled":
            process.kill()
        else:
            go_on(process)
        process.wait()
        yield seconds_until_nothing_is_left(names)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("vm")
    parser.add_argument("image")
    parser.add_argument("--times", type=int, default=10)
    parser.add_argument("--at-once", type=int, default=4)
    arguments = parser.parse_args()
    before = containers()
    good = True
    with concurrent.futures.ThreadPoolExecutor(arguments.at_once) as pool:
        plays = {ending: [(play_in_one_image, ending)] for ending in IN_ONE_IMAGE}
        plays |= {ending: [(play_in_an_image_of_its_own, ending)] * arguments.times for ending in ONE_IMAGE_EACH}
        running = {
            ending: [pool.submit(lambda play, name: list(play(arguments, name)), *each) for each in some]
            for ending, some in plays.items()
        }
    for ending, some in running.items():
        try:
            seconds = [each for one in some for each in one.result()]
        except ExampleFailed as failure:
            good = False
            print(f"{ending}: {failure}", flush=True)
            continue
        gone = [each for each in seconds if each is not None]
        good = good and len(gone) == arguments.times
        slowest = f", the slowest after {max(gone):.1f} s" if gone else ""
        print(f"{ending}: nothing left {len(gone)} of {arguments.times} times{slowest}", flush=True)
    after = containers()
    same = [each for each in before if after.get(each) == before[each]]
    print(f"{len(same)} of the {len(before)} containers that ran before still run, with the same start time")
    for each in before.keys() - set(same):
        good = False
        print("  CHANGED:", *before[each])
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main())

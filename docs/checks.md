# Checks

The tests of the library use a real Docker. The directory [checks](../checks) holds
three more programs, which look at the library from outside. CI runs them on each
version of Pharo, on Linux.

They need Python 3 and the `docker` command, and an image with the group `Checks` of
the baseline. `VM` is the program of the virtual machine itself, not a script around it.

## Nothing is left

```sh
python checks/nothing_left.py --times 10 VM my.image
```

It ends a test, or the whole image, in each of these ways, and looks for the container,
its network and its volume for at most a minute: the test passes, fails, signals an error
in `setUp`, runs out of time, has its process terminated; the image quits, ends without
quitting, or is ended with `kill -9`. It also looks whether the other containers on the
machine still run, with the same start time.

Each ending has a session of its own, so the script runs some of them at the same time:
four, or the number given with `--at-once`.

## Two at once

```sh
python checks/two_at_once.py --times 10 VM my.image
```

It runs the tests of the library in two images at the same time. When a test fails, it
prints the exceptions of all tests that failed. Some examples in the tests fail on purpose.

## The same as testcontainers-python

[scenarios.json](../checks/scenarios.json) is a table of scenarios: ports, environment,
copied files, commands, networks, each way of waiting, containers that stop early, waits
that run out of time and missing images. This library and
[testcontainers-python](https://github.com/testcontainers/testcontainers-python) 4.15.0
both run it. The third program compares the results, and all fields of `docker inspect` of
the running containers.

```sh
pip install testcontainers==4.15.0
python checks/python_side.py checks/scenarios.json python.json
VM --headless my.image eval "TCComparison run: 'checks/scenarios.json' writeTo: 'pharo.json'"
python checks/compare.py pharo.json python.json
```

It prints each difference with its reason. It fails on a difference without one, also when
one side saw something else than its reason is about, and when a side did not look at all the
containers. The table also says which scenarios end with an error. So the program fails when
both sides see the same error where there should be none. `checks/test_compare.py` tests that.

These are the differences in what a test sees:

- After a container that accepts connections late, Python goes on too early. It takes the
  connection that Docker accepts for the service.
- Python accepts a number of times for a line of the log, and goes on after the first.
- When a container stops while Python waits for a command, Python says at the end of the time
  limit that the time is over. This library says at once that it stopped.
- When nothing listens on a port, Python takes the connection that Docker accepts for a
  success, also when the container stops a moment later. This library waits, and says that
  the container stopped or that the time is over.

## The tests of other projects

Three projects were tried, unchanged, with a service that this library started, and again
with the same image started by hand with `docker run`. The images held nothing but the
project and this library.

| Project | Commit | Service | Tests that passed, with the library | With `docker run` |
| --- | --- | --- | --- | --- |
| [P3](https://github.com/svenvc/P3) | `52ee2e9` | `postgres:18.7-alpine` | 96 of 96 | 96 of 96 |
| [RediStick](https://github.com/mumez/RediStick), on Linux | `f8f6398` | `redis:8.12.2` | 435 of 435 | 435 of 435 |
| RediStick, on macOS | `f8f6398` | `redis:8.12.2` | 433 of 435 | 433 of 435 |
| [opentelemetry-pharo](https://github.com/Gabriel-Darbord/opentelemetry-pharo), gRPC integration | `d9d1aa0` | Collector contrib 0.157.0 | 3 of 3 | 3 of 3 |

**P3** takes the address through `P3ClientTest url: container url`.

**RediStick** has tests for streams that always connect to `localhost:6379`. The container
got this fixed port through `customize:`:

```smalltalk
TCRedis new
	customize: [ :request |
		(request at: 'HostConfig') at: 'PortBindings' put: {
			('6379/tcp' -> { { ('HostIp' -> '127.0.0.1'). ('HostPort' -> '6379') } asDictionary }) } asDictionary ];
	start
```

With a free port, the other tests pass, and those for streams cannot connect.
On macOS, `testGetRange` and `testBasicPubsub` fail with both ways to start Redis: reading
zero bytes from a socket there closes it in Pharo. On Linux, the tests ran eight times in each
way. In about half of the runs, with both ways to start Redis, one test failed:
`testGroupPollWithDelete` or `testSearchSimpleHashes`, which depend on timing. The table shows the
other runs.

**opentelemetry-pharo** takes the address of the Collector, and the place of the files it
writes, from its environment variables. Its own configuration of the Collector was given to
`configuration:`, and the directory of the files to `mount:at:`.

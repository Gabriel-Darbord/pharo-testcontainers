# Settings

## Finding Docker

The library looks for Docker as the `docker` command does, and takes the first of:

1. the environment variable `DOCKER_HOST`;
2. the context named in the environment variable `DOCKER_CONTEXT`;
3. the current context, from `config.json` in `~/.docker` or `DOCKER_CONFIG`;
4. the socket `/var/run/docker.sock`.

A configuration file that is empty, or that is no JSON, names no context, as for the `docker`
command.
A context that names no host stands for the default socket. One without an endpoint
for Docker is a `TCDockerNotFound`, and so is an address that is not complete.

It connects to addresses that start with `unix://` or `tcp://`.

- **SSH** (`ssh://`) and **TLS** (`DOCKER_TLS_VERIFY`) are not supported. Open a
  tunnel, and set `DOCKER_HOST` to its local end:
  `ssh -L /tmp/docker.sock:/var/run/docker.sock user@machine`. Then set
  `DOCKER_HOST=unix:///tmp/docker.sock`, `TESTCONTAINERS_HOST_OVERRIDE=machine` and
  `TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE=/var/run/docker.sock`.
- The path of a Unix socket has to be short: on Linux, less than 64 characters. This
  is a limit of the virtual machine. A symbolic link gives a long path a short name.

An image that is started from the desktop, and not from a terminal, may not have your
environment variables. It still finds the current context.

## Environment variables

Each one can also be set in the image, with a message to `TCSettings current`.
`TCSettings reset` goes back to the environment variables. An image that is saved keeps
what was set in it.

| Variable | Message | Meaning |
| --- | --- | --- |
| `TESTCONTAINERS_WITHOUT_DOCKER` | `skipWithoutDocker:` | `skip` skips the tests that need Docker when there is none. Else they fail. |
| `TESTCONTAINERS_HOST_OVERRIDE` | `containerHost:` | The address under which this image reaches the ports of containers. |
| `TESTCONTAINERS_RYUK_DISABLED` | `reaperDisabled:` | `true` does without [Ryuk](cleaning-up.md). |
| `TESTCONTAINERS_RYUK_PRIVILEGED` | `reaperPrivileged:` | `true` gives Ryuk a privileged container. |
| `TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE` | `reaperSocketPath:` | The path of the socket of Docker, on the machine where Docker runs, for Ryuk. |
| `RYUK_CONTAINER_IMAGE` | `reaperImage:` | Another image of Ryuk, for example from your own registry. |

All but the first have the same name and meaning as in other Testcontainers projects.
The library does not read their file `.testcontainers.properties`.

An image that runs in a container itself, with the socket of Docker mounted, reaches
the other containers through the machine, not through `127.0.0.1`. Set
`TESTCONTAINERS_HOST_OVERRIDE` to the address of the machine as the container sees it.

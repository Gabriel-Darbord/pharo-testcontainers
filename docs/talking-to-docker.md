# Talking to Docker

There are two ways to use Docker from a program: run the `docker` command, or send
requests to the HTTP API of its daemon. The library uses the HTTP API.

## Why

- **It needs nothing else.** Docker listens on a Unix socket by default. The class
  `Socket` of Pharo offers no Unix sockets, but the socket plugin of the virtual
  machine does. It resolves the path of a socket to an address, and connects to it as
  to any other address. So there is no native library, no library for processes, and the
  `docker` command does not have to be installed.
- **The image stays responsive.** The sockets of Pharo wait without blocking the
  virtual machine.
- **Errors are clear.** An answer has a status and a message. Those of a command are
  text to take apart, which can change with its version.
- **There are no processes to look after.** A command that hangs is one more thing to
  clean up.

## What it costs

- The library reads the contexts of Docker itself.
- It does not use the helpers that store the passwords of registries. Download such an
  image with `docker pull` first.
- It does not speak TLS or SSH: see [Settings](settings.md).
- The path of the socket has to be short.

## Version of the API

The requests are written for version 1.44 of the API. The library asks the daemon which
versions it knows, and uses the nearest one.

`TCDockerClient` sends the requests. It has only what the library needs, and is not a
client for all of the API.

# Testcontainers for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-testcontainers/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-testcontainers/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

An SUnit test says which service it needs, such as PostgreSQL or Redis. It gets
a new one in a Docker container, ready to use, on a free port. The container is
removed after the test, also when the test fails or the whole image dies.

```smalltalk
TestCase << #VisitsTest
	package: 'MyProject-Tests'

VisitsTest >> testVisitsAreCounted

	| redis client |
	redis := TCRedis new start.
	client := SocketStream openConnectionToHostNamed: redis host port: redis port.
	client sendCommand: 'INCR visits'.
	self assert: client nextLine equals: ':1'.
	client close
```

Nothing has to be prepared or cleaned up. The first run takes longer, because
Docker downloads the image of Redis.

## Install

You need Docker, and an image of Pharo on Linux or macOS. The `docker` command
is not needed.

```smalltalk
Metacello new
	githubUser: 'Gabriel-Darbord' project: 'pharo-testcontainers' commitish: 'main' path: 'src';
	baseline: 'Testcontainers';
	load
```

To use it in the tests of a project, add it to the baseline of the project:

```smalltalk
spec
	baseline: 'Testcontainers' with: [
		spec repository: 'github://Gabriel-Darbord/pharo-testcontainers:main/src' ];
	package: 'MyProject-Tests' with: [
		spec requires: #( 'MyProject' 'Testcontainers' ) ]
```

## What it does

- It has a class for PostgreSQL, Redis, MongoDB, RabbitMQ and the OpenTelemetry
  Collector. [Another service](docs/services.md) takes a few lines.
- It starts [any container](docs/containers.md): image, command, environment,
  files, ports, labels and networks.
- It [waits](docs/waiting.md) until the service is ready: for a port, a line of
  the log, an HTTP answer, a command or a health check.
- A container lasts for [one test, one test class or a whole run](docs/sunit.md).
  A failing test shows the end of the log of its containers.
- It [cleans up](docs/cleaning-up.md) what it created, and nothing else. Other
  containers on the same Docker are never touched.

## What it does not cover

- Windows was not tried.
- Docker is the only container engine it is made for. Podman was not tried.
- It does not log in to registries, build images or read Compose files.
- It does not talk to Docker with TLS or directly over SSH.

[Settings](docs/settings.md) says what to do in the last two cases.

## Documentation

- [Containers](docs/containers.md): describe a container, start it and use it.
- [Waiting](docs/waiting.md): say when a container is ready.
- [SUnit](docs/sunit.md): share a container between tests, and run without
  Docker.
- [Services](docs/services.md): the ready-made ones, and how to write another.
- [Cleaning up](docs/cleaning-up.md): what is removed, when, and by whom.
- [Settings](docs/settings.md): how Docker is found, and the environment
  variables.
- [Talking to Docker](docs/talking-to-docker.md): why the library uses the HTTP
  API of Docker.
- [Checks](docs/checks.md): how the library was compared with
  testcontainers-python, and tried with the tests of three projects.
- [Development](docs/development.md): run the tests and change the library.
- [Changelog](CHANGELOG.md)

## Other projects

This project is independent. It is not part of the
[Testcontainers](https://testcontainers.com) projects of Docker, and Docker does
not support it. It follows their ideas, uses their container
[Ryuk](https://github.com/testcontainers/moby-ryuk) to clean up, and gives the
settings the same names.

[Pharo-Docker](https://github.com/astares/Pharo-Docker) is the project to look at
when you want to work with Docker from the Pharo IDE: it runs the `docker`
command for you and lets you browse images from Spotter.

## License

[MIT](LICENSE)

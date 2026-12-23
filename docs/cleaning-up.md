# Cleaning up

Everything the library creates carries the label
`org.testcontainers.session-id`, with a value that only this run of the image has.
Only what carries this label, or what the library created and knows by the
identifier Docker gave to it, is removed. Nothing is looked up by its image or its
name, and nothing is pruned. Other containers on the same Docker are safe.

## Who removes what, and when

| What ends | Who removes | When |
| --- | --- | --- |
| A test, in whatever way | the library | at the end of the test |
| A test class with a resource | the library | after its last test |
| The image quits | the library | before it quits, for at most 30 seconds |
| The virtual machine is killed or crashes | Ryuk | about ten seconds later |
| Pharo ends with an exit code, without quitting | Ryuk | about ten seconds later |

A container is removed with its volumes that have no name.

The command line of Pharo ends the virtual machine without telling the image that it
quits, for example after `pharo my.image test`. The containers of tests are gone by
then. Ryuk removes those that last a whole run.

## Ryuk

[Ryuk](https://github.com/testcontainers/moby-ryuk) is a small container of the
Testcontainers projects. The library starts one before the first container of a
session, and pins its image by version and digest. It sends its label to Ryuk on a
connection that stays open. When the connection closes, for whatever reason, Ryuk
waits ten seconds, removes all that carries the label, and then itself.

One moment is not covered. When the virtual machine is killed after it created the
container of Ryuk and before it started it, this container stays. It never ran, and
nothing else of the session exists yet.

When Ryuk is gone although the image still runs, the next container that starts
brings a new one.

Ryuk needs the socket of Docker inside its container. With this socket it could do
everything with Docker. This is the price of cleaning up after an image that is dead.

## Where Ryuk cannot run

Some systems do not let a container use the socket of Docker: a hardened Linux, some
CI services, a Docker without root. The library then starts no container, and signals
`TCReaperNotStarted`, which says why. There are three ways on:

- Set `TESTCONTAINERS_RYUK_PRIVILEGED=true`, when the system asks for a privileged
  container.
- Set `TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE` to the path of the socket on the machine
  where Docker runs, when it is not found.
- Set `TESTCONTAINERS_RYUK_DISABLED=true` to go on without Ryuk. Tests and an image
  that quits still clean up. But when the image dies, its containers stay. On a CI
  service that throws the machine away after each job, this does no harm.

To remove by hand what a dead image left, use its label:

```sh
docker ps --all --filter label=org.testcontainers.lang=pharo
```

This also shows the containers of images that still run. Look at their label
`org.testcontainers.session-id` before you remove one.

## An image that is saved

- An image that is saved and goes on keeps its containers.
- An image that is saved and quits removes them first.
- When a saved image starts again, it begins a new session. A container object from
  before knows that it is not started: it signals `TCContainerNotStarted`, and never
  leads to a port that may belong to somebody else by now.

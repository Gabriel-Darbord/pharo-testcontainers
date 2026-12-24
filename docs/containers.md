# Containers

A `TCContainer` is first a description. `start` creates the container, waits until
it is ready and answers it.

```smalltalk
web := (TCContainer image: 'nginx:1.31.11-alpine')
	exposePort: 80;
	copy: 'hello' to: '/usr/share/nginx/html/index.html';
	waitForHttp: '/' onPort: 80;
	start.

('http://' , (web addressFor: 80)) asZnUrl retrieveContents. "'hello'"
```

In a test, the container is removed when the test ends. Elsewhere, for example in
a Playground, it lives until you send it `stop` or the image quits.

## Describe it

| Message | What it does |
| --- | --- |
| `TCContainer image: 'redis:8.12.2'` | Chooses the image. It needs a tag or a digest. |
| `command: #( 'sleep' '60' )` | Replaces the command of the image. |
| `command: 'echo hello; sleep 60'` | The same, with a string for the shell of the container. |
| `entrypoint: #( '/bin/tool' )` | Replaces the program that the image starts. |
| `environmentAt: 'LANG' put: 'C'` | Sets an environment variable. |
| `copy: 'text' to: '/etc/my.conf'` | Writes a file before the container starts. Bytes work too. |
| `copy: 'text' to: '/run.sh' mode: 8r755` | The same, with the mode of the file. |
| `copyFile: aFileReference to: '/data'` | Copies a file, or a directory with all that is in it. Their modes are kept. |
| `mount: aFileReference at: '/data'` | Shares a file or a directory of the machine where Docker runs. |
| `exposePort: 80` | Makes a port reachable. Write `'53/udp'` for a UDP port. |
| `labelAt: 'com.example.team' put: 'red'` | Adds a label. Labels that start with `org.testcontainers` are refused. |
| `network: aNetwork alias: 'db'` | Joins a network, under a name. |
| `waitFor: aWait` | Says when the container is ready: see [Waiting](waiting.md). |
| `timeLimit: 2 minutes` | How long each condition may take. The default is one minute. |
| `customize: aBlock` | Changes the request that is sent to Docker. The same labels are refused in it. |

What is copied belongs to `root` in the container. A service that runs as another user
cannot read a file that only its owner may read: give such a file another mode with
`copy:to:mode:`. A link is copied as the file or the directory it leads to, and one that
leads nowhere is left out. The directory at the path itself, here `/data`, keeps the mode it
has in the container.

An image without a tag is refused. Docker would take `latest`, and a test would
change from one day to the next. For the same result each time, add the digest:
`'redis:8.12.2@sha256:…'`.

`start` returns when the container is ready. When two processes start the same container, there
is one container, and both wait for it.

When Docker does not have the image yet, it is downloaded. The library does not
log in to registries. For an image that needs a login, run `docker pull` first.

## Use it

| Message | What it answers |
| --- | --- |
| `host` | The address of the host, `127.0.0.1` for a local Docker. |
| `portFor: 80` | The port of the host that leads to the port 80 of the container. |
| `addressFor: 80` | Both, as in `'127.0.0.1:55001'`. |
| `log` | What the container wrote until now: `contents`, `lines`, `output`, `errorOutput`. |
| `run: #( 'ls' '/etc' )` | The result of a command in the container: `exitCode`, `isSuccess`, `output`, `errorOutput`. |
| `contentsOfFile: '/etc/hosts'` | The bytes of a file of the container. A link is followed, and a directory is an error. |
| `details` | What `docker inspect` shows. |
| `isRunning` | Whether its program still runs. |
| `stop` | Stops the container at once and removes it with its volumes. |

## No fixed name, no fixed port

Docker chooses the name of a container and its ports on the host. So two images, or
two agents, can run the same tests at the same time.

On macOS and Windows, Docker runs in a virtual machine, and does not always see that
another program has a port of the host. The client of a test would then talk to this
program. So the library looks for some free ports just before it creates the container, and
Docker chooses among them. They are from 32768 to 49151: macOS and Windows give the ports
above these to their programs. A program that takes the port after this look is not noticed.
When Docker is on another machine, the look says nothing about the ports there.

Docker publishes the ports on all the network interfaces of the machine, as the
other Testcontainers libraries do. On a network you do not trust, give the address
yourself:

```smalltalk
container customize: [ :request |
	((request at: 'HostConfig') at: 'PortBindings') do: [ :bindings |
		bindings first at: 'HostIp' put: '127.0.0.1' ] ]
```

`customize:` receives the body of the request that
[creates a container](https://docs.docker.com/reference/api/engine/), with the names
of the API of Docker. It is the way to all that has no message here. With it you can
also ask for a fixed port, by a value in `HostPort`. Do this only for a client that
cannot be told another port: two such tests cannot run at the same time.

## Networks

Containers on one `TCNetwork` reach each other by an alias, on the ports of the
containers.

```smalltalk
network := TCNetwork new.
web := (TCContainer image: 'nginx:1.31.11-alpine')
	network: network alias: 'web';
	waitForLog: 'start worker process';
	start.
client := (TCContainer image: 'alpine:3.25.1')
	network: network;
	command: #( 'sleep' '600' );
	start.
(client run: #( 'wget' '-qO-' 'http://web/' )) output
```

The first container that joins creates the network, and the last one that leaves
removes it.

## Errors

All errors are subclasses of `TCError`. Their message says what to do.

| Error | When |
| --- | --- |
| `TCDockerNotFound` | Nothing listens where Docker should be, or this user may not open its socket. |
| `TCDockerNotAnswering` | Something listens there and does not answer as Docker in time. |
| `TCImageNotFound` | Docker neither has the image nor can download it. |
| `TCContainerStopped` | The container stopped while the library waited for it. |
| `TCWaitTimedOut` | The container was not ready within the time limit, and Docker does not say that it stopped. |
| `TCContainerNotStarted` | You asked for something that only a started container has. |
| `TCReaperNotStarted` | Ryuk could not start: see [Cleaning up](cleaning-up.md). |
| `TCDockerError` | Docker refused a request, for the reason in the message. |

`TCDockerNotFound` and `TCDockerNotAnswering` are both a `TCDockerUnavailable`.

The image stays responsive while a container starts: only the process that sent
`start` waits.

# Waiting until a container is ready

A container that runs is often not ready: a database first prepares its files. A
test that connects too early fails from time to time. So `start` returns only when
the container is ready.

| Condition | Ready when |
| --- | --- |
| `TCWaitForPort on: 5432` | something in the container listens on this port, and connections reach it |
| `TCWaitForLog line: 'ready'` | a line of the log holds this text |
| `TCWaitForLog regex: 'started in \d+ ms'` | a line of the log matches this expression |
| `(TCWaitForLog line: 'ready') times: 2` | that many lines do |
| `TCWaitForHttp path: '/health' port: 8080` | the answer has a status from 200 to 299 |
| `(TCWaitForHttp path: '/' port: 8080) status: 401` | the answer has this status |
| `(TCWaitForHttp path: '/' port: 8080) condition: [ :response \| … ]` | the block answers true for the `ZnResponse` |
| `TCWaitForCommand command: #( 'redis-cli' 'ping' )` | the command ends in the container with the exit code 0 |
| `TCWaitForHealthCheck new` | the health check of the image says `healthy` |

```smalltalk
(TCContainer image: 'postgres:18.7-alpine')
	environmentAt: 'POSTGRES_PASSWORD' put: 'secret';
	waitFor: (TCWaitForCommand command: #( 'pg_isready' '-h' '127.0.0.1' ));
	waitFor: ((TCWaitForPort on: 5432) timeLimit: 10 seconds);
	start
```

- Several conditions are met one after the other. The container is ready when all
  of them are met.
- Without any condition, the container is ready when its exposed TCP ports accept
  connections.
- `waitForLog:` and `waitForHttp:onPort:` are short forms for the common cases.
- A condition on a port also exposes this port.

## Time limits

Each condition has a time limit: its own `timeLimit:`, else the one of the
container, which is one minute by default. The time to download the image does not
count.

The limit is for the whole wait. A command or an HTTP answer that has begun is ended when
the time is over, even when it goes on writing.

An HTTP request can get lost while the service starts. So when there is no whole answer after
five seconds, the library sends another request, and then waits twice as long each time. The
earlier requests stay open, and the first right answer to any of them counts. So a service that
is slow to answer is ready as soon as one answer fits in the time limit, but it can get several
requests at the same time.

A wait for an HTTP status does not read the body of the answer. A `condition:` receives the
whole body, in memory. A text that does not fit its encoding is read as Latin-1. An answer
that cannot be read to its end, for example because the service closed the connection in the
middle, is no answer yet: the condition does not see it. Only an answer without a
`Content-Length` and without chunks does not tell where it ends. It is then taken as whole
when the connection is closed.

## When it goes wrong

A container that stops while the library waits is a `TCContainerStopped` at once,
not at the end of the time limit. A look that goes on although the container stopped is
ended. The state of the container has the last word: when it stopped during a look, it is
not ready, whatever this look saw. At the end of the time limit, Docker has five seconds to
tell this state. A container that is not ready in time is a `TCWaitTimedOut`. Both show the
last lines of the log, and the second one also says what the last look saw that had the time
to end. The container is then removed.

The log is the exception. A container may write the line that is waited for and then end,
because its work is done. The condition is met all the same.

## Why a port needs more than a connection

Docker itself listens on the port of the host as soon as the container is started.
It accepts a connection before the service in the container listens, and then closes
it, on a busy machine not at once. So `TCWaitForPort` looks whether the connection
stays open for a short moment, and then asks the container what listens in it: it reads
`/proc/net/tcp` there with `cat`. A service that listens only on `127.0.0.1` inside the
container does not count, because Docker does not reach it. When the image has no `cat`,
the connection has to stay open for a whole second.

Some services accept connections before they can work with them. For those, add a
condition that asks the service itself, as the ready-made
[services](services.md) do.

## Your own condition

Make a subclass of `TCWait` with two methods. The library repeats the look, watches
the time and the container, and builds the message of an error. It also ends a look that
takes too long, so most conditions do not need the number of seconds. A condition that a
container can meet although it ended also answers true to `canBeMetWhenStopped`.

```smalltalk
TCWait << #WaitForFile
	slots: { #path };
	package: 'MyProject-Tests'

WaitForFile >> path: aString
	path := aString

WaitForFile >> description
	^ 'the file ' , path

WaitForFile >> isMetBy: aContainer within: seconds
	^ (aContainer run: { 'test'. '-e'. path }) isSuccess
```

```smalltalk
container waitFor: (WaitForFile new path: '/ready')
```

When Docker refuses what the look asks for, as it does while a container stops, the
condition is not met yet. Any other error in the look goes to whoever sent `start`, unless
the container stopped: that is then the `TCContainerStopped`. So handle the errors that
only mean "not yet", such as a refused connection, and answer false.

A look can also use the conditions of the library: each of them answers `isMetBy:within:`. Here,
one of two addresses is enough. The container does not know these inner conditions, so expose
their ports yourself:

```smalltalk
isMetBy: aContainer within: seconds
	^ #( '/health' '/' ) anySatisfy: [ :path |
		(TCWaitForHttp path: path port: 80) isMetBy: aContainer within: 5 ]
```

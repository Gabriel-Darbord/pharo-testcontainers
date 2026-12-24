# SUnit

The library ties containers to tests by itself. A test class needs no special
superclass.

## A container for one test

Start it in the test or in `setUp`. There is nothing to write in `tearDown`.

```smalltalk
OrderTest >> setUp
	super setUp.
	database := TCPostgreSQL new start
```

The container is removed when the test ends: when it passes, fails, signals an
error (also in `setUp`), runs out of time, or when its process is terminated.

## A container for a test class

A container that takes long to start can serve all the tests of a class. Make a
subclass of `TCContainerResource`:

```smalltalk
TCContainerResource << #OrderDatabase
	package: 'MyProject-Tests'

OrderDatabase >> newContainer
	^ TCPostgreSQL new database: 'orders'

OrderDatabase >> prepareContainer: aContainer
	aContainer run: #( 'psql' '-U' 'postgres' '-d' 'orders' '-c' 'CREATE TABLE item (name text)' )
```

The test class names it, and the tests ask it for the container:

```smalltalk
OrderTest class >> resources
	^ { OrderDatabase }

OrderTest >> testNoItem
	| url |
	url := OrderDatabase current container url.
	…
```

The container starts before the first test and is removed after the last one.
Several test classes of one suite can name the same resource. The tests see what
the earlier ones left in the service, so clean up in `setUp`.

When the container cannot start, each test that asks for it fails with the reason.
The other tests run.

## A container for a whole run

By default, each suite starts the container again. To keep it until the image quits,
answer true on the class side:

```smalltalk
OrderDatabase class >> lastsWholeRun
	^ true
```

## Time limits

SUnit gives a test a time limit, ten seconds by default. The time a container
takes to start does not count: waiting for a container has
[its own limits](waiting.md). Reading the logs for the message of a failure does not
count either. What the test does with its container counts.

## Failing tests show the log

When a test fails or signals an error, the last lines of the log of its containers
are added to the message. This includes the containers of its resources.

## Without Docker

A test that needs a container fails when there is no Docker, with a message that
says what to do. So a build without Docker does not pass by accident.

To skip these tests instead, set the environment variable
`TESTCONTAINERS_WITHOUT_DOCKER=skip`, or in the image:

```smalltalk
TCSettings current skipWithoutDocker: true
```

SUnit then reports each of them as skipped. All other errors, such as an image that
does not exist, still fail the test.

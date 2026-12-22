"
I am a container that several tests share. A subclass says which one:

	TCContainerResource << #MyDatabase
		package: 'MyProject-Tests'

	MyDatabase >> newContainer
		^ TCPostgreSQL new

A test class names me among its resources and asks me for the container:

	MyTest class >> resources
		^ { MyDatabase }

	MyTest >> testSomething
		self assert: (MyDatabase current container run: #( 'pg_isready' )) isSuccess

The container starts before the first test and is removed after the last one, as any TestResource. A subclass that answers true to #lastsWholeRun, on its class side, keeps it until the image quits: every suite of the run then uses the same container.

When the container cannot start, each test that asks for it fails, or is skipped, with the reason, and the other tests run.
"
Class {
	#name : 'TCContainerResource',
	#superclass : 'TestResource',
	#instVars : [
		'container',
		'failure'
	],
	#category : 'Testcontainers-SUnit',
	#package : 'Testcontainers',
	#tag : 'SUnit'
}

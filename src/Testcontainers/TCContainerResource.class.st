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

What all the tests need in the container, such as tables, is prepared once in #prepareContainer:.

When the container cannot start or be prepared, each test that asks for it fails, or is skipped, with the reason, and the other tests run.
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

{ #category : 'testing' }
TCContainerResource class >> isAbstract [

	^ self == TCContainerResource
]

{ #category : 'testing' }
TCContainerResource class >> lastsWholeRun [
	"Whether the container is kept from one suite to the next, until the image quits."

	^ false
]

{ #category : 'private' }
TCContainerResource class >> makeAvailable [
	"A test that is run alone makes its resources available within its own time limit."

	^ TCTestService withoutTimeLimitDo: [ super makeAvailable ]
]

{ #category : 'accessing' }
TCContainerResource >> container [
	"The running container. When it could not start, fail or skip the test that asks. Each test signals a copy, because a failing test adds the logs of its own containers to the message."

	failure ifNotNil: [
			TCTestService skipIfAskedFor: failure.
			failure copy signal ].
	^ container
]

{ #category : 'instance creation' }
TCContainerResource >> newContainer [
	"Answer the description of the container. I start it."

	^ self subclassResponsibility
]

{ #category : 'running' }
TCContainerResource >> prepareContainer: aContainer [
	"Called once, when the container is ready. A subclass can put in it what all the tests need."

	
]

{ #category : 'running' }
TCContainerResource >> setUp [
	"SUnit ends a whole suite when a resource signals an error here. So I keep the error, or the assertion that failed, for the tests that ask for the container."

	super setUp.
	[
		container := self class lastsWholeRun
			             ifTrue: [ TCSession current sharedContainerFor: self class ifAbsentPut: [ self startContainer ] ]
			             ifFalse: [ self startContainer ] ]
		on: TestResult failure , TestResult error
		do: [ :error | failure := error ]
]

{ #category : 'running' }
TCContainerResource >> startContainer [
	"When the preparation fails, the log is read before the container is removed."

	| started |
	started := self newContainer start.
	[
		[ self prepareContainer: started ]
			on: TestResult failure , TestResult error
			do: [ :error |
					TCTestService addLogsOf: { started } to: error.
					error pass ] ] ifCurtailed: [ started stop ].
	^ started
]

{ #category : 'accessing' }
TCContainerResource >> startedContainer [
	"The container, or nil when it could not start."

	^ container
]

{ #category : 'running' }
TCContainerResource >> tearDown [

	(container isNotNil and: [ self class lastsWholeRun not ]) ifTrue: [ container stop ].
	super tearDown
]

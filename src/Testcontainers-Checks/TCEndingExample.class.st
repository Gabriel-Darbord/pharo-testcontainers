"
I end in each way a test, or the whole image, can end. The script checks/nothing_left.py runs me from outside and looks at what is left in Docker. My methods do not start with test, so that nothing else runs them.

My container is a PostgreSQL, because its image has a volume, and it is on a network. I say on the standard output what I did, and wait for a line on the standard input.

	TCEndingExample play: #passes times: 10.
	TCEndingExample playOnce: #quits
"
Class {
	#name : 'TCEndingExample',
	#superclass : 'TestCase',
	#instVars : [
		'isWaiting'
	],
	#category : 'Testcontainers-Checks',
	#package : 'Testcontainers-Checks'
}

{ #category : 'private' }
TCEndingExample class >> end: aTestCase [
	"A test that is terminated is terminated from outside, as when somebody closes its debugger."

	| process |
	aTestCase selector = #isTerminated ifFalse: [ ^ aTestCase run ].
	process := [ aTestCase run ] fork.
	[ aTestCase isWaiting ] whileFalse: [ 10 milliSeconds wait ].
	process terminate
]

{ #category : 'running' }
TCEndingExample class >> play: aSelector times: anInteger [
	"This image is still alive when the script looks at what is left of a test. So what is gone was removed by the end of the test alone."

	anInteger timesRepeat: [
			| session |
			session := TCSession new.
			TCSession use: session during: [
					self end: (self selector: aSelector).
					self sayAndWait: 'ended'.
					session close ] ]
]

{ #category : 'running' }
TCEndingExample class >> playOnce: aSelector [
	"For the endings after which there is no image any more."

	(self selector: aSelector) run
]

{ #category : 'private' }
TCEndingExample class >> sayAndWait: aString [
	"The script answers with one line."

	Stdio stdout
		nextPutAll: aString;
		lf;
		flush.
	Stdio stdin next
]

{ #category : 'examples' }
TCEndingExample >> exitsWithoutQuitting [
	"The primitive ends the virtual machine at once. No class is told."

	Smalltalk exitSuccess
]

{ #category : 'examples' }
TCEndingExample >> fails [

	self fail: 'on purpose'
]

{ #category : 'examples' }
TCEndingExample >> isKilled [
	"The script ends the virtual machine with kill -9."

	self waitForTheEnd
]

{ #category : 'examples' }
TCEndingExample >> isTerminated [

	self waitForTheEnd
]

{ #category : 'testing' }
TCEndingExample >> isWaiting [

	^ isWaiting ifNil: [ false ]
]

{ #category : 'examples' }
TCEndingExample >> passes [

	self assert: true
]

{ #category : 'examples' }
TCEndingExample >> quits [

	self timeLimit: 1 hour.
	Smalltalk snapshot: false andQuit: true
]

{ #category : 'examples' }
TCEndingExample >> runsOutOfTime [

	self timeLimit: 500 milliSeconds.
	1 hour wait
]

{ #category : 'running' }
TCEndingExample >> setUp [
	"Say what the script has to look for: the session, the container and its volume. Go on when it saw that they are there."

	| container volume |
	super setUp.
	isWaiting := false.
	container := self startedContainer.
	volume := (container details at: 'Mounts') first at: 'Name'.
	self class sayAndWait: (' ' join: {
				 'started'.
				 testSelector.
				 TCSession current id.
				 container id.
				 volume }).
	testSelector = #signalsAnErrorInSetUp ifTrue: [ self error: 'on purpose' ]
]

{ #category : 'examples' }
TCEndingExample >> signalsAnErrorInSetUp [
	"See #setUp."

	
]

{ #category : 'private' }
TCEndingExample >> startedContainer [
	"The result of a test does not keep its error. So say here why nothing started, for the script to show it."

	^ [
		  TCPostgreSQL new
			  network: TCNetwork new alias: 'database';
			  start ]
		  on: Error
		  do: [ :error |
				  Stdio stdout
					  nextPutAll: error description;
					  lf;
					  flush.
				  error pass ]
]

{ #category : 'helpers' }
TCEndingExample >> waitForTheEnd [

	self timeLimit: 1 hour.
	isWaiting := true.
	1 hour wait
]

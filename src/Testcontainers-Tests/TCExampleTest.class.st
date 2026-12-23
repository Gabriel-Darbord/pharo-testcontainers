"
I am not a test of the library. My methods end in each way a test can end, and TCTestServiceTest runs them to see what is left. Their names do not start with test, so that nothing else runs them.

	(TCExampleTest selector: #passes) run
"
Class {
	#name : 'TCExampleTest',
	#superclass : 'TestCase',
	#instVars : [
		'container'
	],
	#classInstVars : [
		'lastContainer',
		'lastId'
	],
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'accessing' }
TCExampleTest class >> lastContainer [

	^ lastContainer
]

{ #category : 'accessing' }
TCExampleTest class >> lastContainer: aContainer [

	lastContainer := aContainer.
	lastId := aContainer id
]

{ #category : 'accessing' }
TCExampleTest class >> lastId [
	"The identifier Docker gave to the last container, which no longer knows it."

	^ lastId
]

{ #category : 'examples' }
TCExampleTest >> fails [

	self assert: 1 equals: 2
]

{ #category : 'examples' }
TCExampleTest >> failsInACustomization [

	(TCContainer image: TCTestImages alpine)
		customize: [ :request | self fail: 'in the customization' ];
		start
]

{ #category : 'examples' }
TCExampleTest >> failsInSetUp [
	"See #setUp."

	
]

{ #category : 'examples' }
TCExampleTest >> passes [
	"The container takes longer to start than the test may take."

	self timeLimit: 700 milliSeconds.
	self startContainer: 'sleep 1; echo from the container; sleep 600'.
	self assert: container isRunning.
	self assert: self executionEnvironment maxTimeForTest equals: 700 milliSeconds
]

{ #category : 'running' }
TCExampleTest >> setUp [

	super setUp.
	testSelector = #passes ifTrue: [ ^ self ].
	self startContainer: 'echo from the container; sleep 600'.
	testSelector = #failsInSetUp ifTrue: [ self error: 'in setUp' ]
]

{ #category : 'examples' }
TCExampleTest >> signalsAnError [

	nil foo
]

{ #category : 'examples' }
TCExampleTest >> skips [

	self skip: 'as an example'
]

{ #category : 'helpers' }
TCExampleTest >> startContainer: aCommand [

	container := (TCContainer image: TCTestImages alpine)
		             command: aCommand;
		             waitForLog: 'from the container';
		             start.
	self class lastContainer: container
]

{ #category : 'examples' }
TCExampleTest >> startsAContainerThatStops [

	self startContainer: 'echo it goes wrong; exit 1'
]

{ #category : 'examples' }
TCExampleTest >> takesTooLong [

	self timeLimit: 500 milliSeconds.
	1 minute wait
]

{ #category : 'examples' }
TCExampleTest >> waitsForever [

	self timeLimit: 1 hour.
	Semaphore new wait
]

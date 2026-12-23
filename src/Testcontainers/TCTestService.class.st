"
I tie containers to the test that starts them. SUnit creates me for each run of tests, by itself, because I am a TestExecutionService. A test class needs no special superclass:

	testSomething
		| redis |
		redis := TCRedis new start.
		...

- I remove the containers and networks of a test when it ends, in whatever way it ends.
- I add the last lines of the logs of its containers to the message of a failure.
- I skip the test when there is no Docker and the settings ask for that.
- I do not count the time a container takes to start in the time limit of the test: waiting for a container has its own limits.

A container started in the setUp of a TestResource is not mine: SUnit runs it outside of any test. See TCContainerResource.
"
Class {
	#name : 'TCTestService',
	#superclass : 'TestExecutionService',
	#instVars : [
		'containers',
		'timeLimit',
		'mutex',
		'startingCount'
	],
	#category : 'Testcontainers-SUnit',
	#package : 'Testcontainers',
	#tag : 'SUnit'
}

{ #category : 'reporting' }
TCTestService class >> addLogsOf: containers to: anException [
	"Give the end of the logs to whoever reads the failure. An error about a container that is not ready already shows its log."

	| logs |
	logs := containers
		        reject: [ :each | self doesMessageOf: anException showLogOf: each ]
		        thenCollect: [ :each | self endOfLogOf: each ].
	logs ifEmpty: [ ^ self ].
	anException messageText: (String streamContents: [ :stream |
				 stream << anException messageText.
				 logs do: [ :each |
						 stream
							 lf;
							 << each ] ])
]

{ #category : 'accessing' }
TCTestService class >> current [
	"The one of the test that runs, or nil outside of a test."

	| execution |
	execution := CurrentExecutionEnvironment value.
	^ execution isTest ifTrue: [ execution findService: self ifAbsent: [ nil ] ]
]

{ #category : 'private' }
TCTestService class >> doesMessageOf: anException showLogOf: aContainer [

	^ (anException isKindOf: TCContainerNotReady) and: [ anException container == aContainer ]
]

{ #category : 'private' }
TCTestService class >> endOfLogOf: aContainer [

	^ [ aContainer endOfLog ]
		  on: TCError
		  do: [ :error | 'The log cannot be read. ' , error messageText ]
]

{ #category : 'controlling' }
TCTestService class >> skipIfAskedFor: anError [
	"The settings say what becomes of a test that needs Docker when there is none."

	((anError isKindOf: TCDockerUnavailable) and: [ TCSettings current skipWithoutDocker ]) ifTrue: [
		TestSkipped signal: anError messageText ]
]

{ #category : 'controlling' }
TCTestService class >> starting: aContainer by: aBlock [
	"Evaluate aBlock, which starts aContainer. Within a test, the container becomes one of the test."

	^ self current ifNil: [ aBlock value ] ifNotNil: [ :service | service starting: aContainer by: aBlock ]
]

{ #category : 'controlling' }
TCTestService class >> withoutTimeLimitDo: aBlock [

	^ self current ifNil: [ aBlock value ] ifNotNil: [ :service | service withoutTimeLimitDo: aBlock ]
]

{ #category : 'registering' }
TCTestService >> addContainer: aContainer [

	containers add: aContainer
]

{ #category : 'controlling' }
TCTestService >> cleanUpAfterTest [
	"SUnit sends me this message in every case: the test passed, failed, ran out of time or was terminated. A container that cannot be removed does not change the result of the test. The session and the reaper still know it."

	[ containers isEmpty ] whileFalse: [
			[ (mutex critical: [ containers removeFirst ]) stop ]
				on: TCError
				do: [ :error | TCSession report: 'could not remove a container: ' , error messageText ] ]
]

{ #category : 'controlling' }
TCTestService >> handleException: anException [
	"A skipped test or a warning is no failure. The time limit of the test does not count here: SUnit repeats its signal as long as the test runs, and would end the reading of the logs."

	(TestResult failure , TestResult error handles: anException) ifFalse: [ ^ self ].
	self withoutTimeLimitDo: [ self class addLogsOf: self startedContainers to: anException ]
]

{ #category : 'initialization' }
TCTestService >> initialize [

	super initialize.
	containers := OrderedCollection new.
	mutex := Mutex new.
	startingCount := 0
]

{ #category : 'accessing' }
TCTestService >> startedContainers [
	"The containers of the test, and those of the resources of its class."

	| shared |
	shared := executionEnvironment testCase resources
		          select: [ :each | (each includesBehavior: TCContainerResource) and: [ each isAlreadyAvailable ] ]
		          thenCollect: [ :each | each current startedContainer ].
	^ containers asArray , shared select: [ :each | each isNotNil and: [ each isStarted ] ]
]

{ #category : 'controlling' }
TCTestService >> starting: aContainer by: aBlock [

	mutex critical: [ containers add: aContainer ].
	^ [ self withoutTimeLimitDo: aBlock ]
		  on: TCDockerUnavailable
		  do: [ :error |
				  self class skipIfAskedFor: error.
				  error pass ]
]

{ #category : 'controlling' }
TCTestService >> withoutTimeLimitDo: aBlock [
	"Starting a container has time limits of its own, and may first pull an image. The time limit of the test is for the test: it starts again afterwards. SUnit cannot switch it off, but accepts a long one. There is none before the first test, when the resources of a suite are set up."

	mutex critical: [
			startingCount = 0 ifTrue: [
					timeLimit := executionEnvironment maxTimeForTest.
					timeLimit ifNotNil: [ executionEnvironment maxTimeForTest: 1 day ] ].
			startingCount := startingCount + 1 ].
	^ aBlock ensure: [
			  mutex critical: [
					  startingCount := startingCount - 1.
					  (startingCount = 0 and: [ timeLimit isNotNil ]) ifTrue: [ executionEnvironment maxTimeForTest: timeLimit ] ] ]
]

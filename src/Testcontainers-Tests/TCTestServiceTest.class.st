"
I run the methods of TCExampleTest, each of which starts a container and ends in its own way, and test that the container is gone and that the result says what it should.
"
Class {
	#name : 'TCTestServiceTest',
	#superclass : 'TCSUnitTestCase',
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'helpers' }
TCTestServiceTest >> assertNothingLeft [

	self deny: TCExampleTest lastContainer isStarted.
	self
		should: [ TCSession current client detailsOfContainer: TCExampleTest lastId ]
		raise: TCDockerError
		withExceptionDo: [ :error | self assert: error isNotFound ]
]

{ #category : 'helpers' }
TCTestServiceTest >> containersOfTheSession [

	| session |
	session := TCSession current.
	^ session client containersLabelled: session label
]

{ #category : 'helpers' }
TCTestServiceTest >> resultOf: aSelector [

	^ self outsideOfThisTest: [ (TCExampleTest selector: aSelector) run ]
]

{ #category : 'tests - reporting' }
TCTestServiceTest >> testAssertionInACustomization [
	"The block runs in the process of the test, so SUnit sees what it signals."

	self assert: (self resultOf: #failsInACustomization) failureCount equals: 1
]

{ #category : 'tests - cleaning' }
TCTestServiceTest >> testErrorInSetUp [

	self assert: (self resultOf: #failsInSetUp) errorCount equals: 1.
	self assertNothingLeft
]

{ #category : 'tests - without Docker' }
TCTestServiceTest >> testFailWithoutDocker [

	self withoutDockerSkipping: false do: [
			| result |
			result := self resultOf: #fails.
			self assert: result skippedCount equals: 0.
			self assert: result errorCount equals: 1 ]
]

{ #category : 'tests - cleaning' }
TCTestServiceTest >> testFailingTest [

	self assert: (self resultOf: #fails) failureCount equals: 1.
	self assertNothingLeft
]

{ #category : 'tests - reporting' }
TCTestServiceTest >> testFailureShowsTheLog [

	#( #fails #signalsAnError #takesTooLong #failsInSetUp ) do: [ :each |
			| message |
			message := self messageOf: (TCExampleTest selector: each).
			self assert: (message includesSubstring: 'from the container') description: message ].
	self assert: ((self messageOf: (TCExampleTest selector: #fails)) beginsWith: 'Got 1 instead of 2')
]

{ #category : 'tests - reporting' }
TCTestServiceTest >> testLogIsShownOnce [

	| message |
	message := self messageOf: (TCExampleTest selector: #startsAContainerThatStops).
	self assert: (message lines count: [ :each | each = 'it goes wrong' ]) equals: 1
]

{ #category : 'tests - cleaning' }
TCTestServiceTest >> testPassingTest [

	| result |
	result := self resultOf: #passes.
	self assert: result passedCount equals: 1.
	self assertNothingLeft
]

{ #category : 'tests - without Docker' }
TCTestServiceTest >> testSkipWithoutDocker [

	self withoutDockerSkipping: true do: [
			| result |
			result := self resultOf: #fails.
			self assert: result skippedCount equals: 1.
			self assert: result failureCount + result errorCount equals: 0.
			self assert: result passedCount equals: 0 ]
]

{ #category : 'tests - reporting' }
TCTestServiceTest >> testSkippedTest [

	self assert: (self resultOf: #skips) skippedCount equals: 1.
	self assertNothingLeft
]

{ #category : 'tests - reporting' }
TCTestServiceTest >> testSlowLogIsShown [

	| message |
	message := self messageOf: (TCExampleTest selector: #takesTooLongWithASlowLog).
	self assert: (message includesSubstring: 'from the container') description: message.
	self assertNothingLeft
]

{ #category : 'tests - cleaning' }
TCTestServiceTest >> testTerminatedTest [

	| process previous |
	previous := TCExampleTest lastId.
	process := self outsideOfThisTest: [ [ (TCExampleTest selector: #waitsForever) run ] fork ].
	[ TCExampleTest lastId = previous ] whileTrue: [ 20 milliSeconds wait ].
	process terminate.
	self assertNothingLeft
]

{ #category : 'tests - cleaning' }
TCTestServiceTest >> testTestOutOfTime [

	self assert: (self resultOf: #takesTooLong) passedCount equals: 0.
	self assertNothingLeft
]

{ #category : 'tests - cleaning' }
TCTestServiceTest >> testTestTerminatedWhileItsContainerStarts [
	"Whatever the moment, the container is never created, or it is removed."

	0 to: 600 by: 40 do: [ :milliseconds |
			| process before |
			before := self containersOfTheSession.
			process := self outsideOfThisTest: [ [ (TCExampleTest selector: #waitsForever) run ] fork ].
			milliseconds milliSeconds wait.
			process terminate.
			self assertCollection: self containersOfTheSession hasSameElements: before ]
]

{ #category : 'tests - cleaning' }
TCTestServiceTest >> testTestWithAnError [

	self assert: (self resultOf: #signalsAnError) errorCount equals: 1.
	self assertNothingLeft
]

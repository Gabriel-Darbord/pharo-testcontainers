"
I run the methods of TCExampleSharedTest and test how long a shared container lasts.
"
Class {
	#name : 'TCContainerResourceTest',
	#superclass : 'TCSUnitTestCase',
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'helpers' }
TCContainerResourceTest >> isLeft: anId [

	| session |
	session := TCSession current.
	^ (session client containersLabelled: session label) includes: anId
]

{ #category : 'helpers' }
TCContainerResourceTest >> runWith: aResource [

	| suite |
	TCExampleSharedTest resource: aResource.
	suite := TestSuite new.
	#( #passes #fails #passes ) do: [ :each | suite addTest: (TCExampleSharedTest selector: each) ].
	^ self outsideOfThisTest: [ suite run ]
]

{ #category : 'helpers' }
TCContainerResourceTest >> sharedContainer [

	^ TCSession current sharedContainerFor: TCExampleRunResource ifAbsentPut: [ self fail: 'there was no container' ]
]

{ #category : 'tests' }
TCContainerResourceTest >> testAssertionThatFailsWhileTheContainerIsPrepared [
	"It is no Error for SUnit. Each test that asks for the container fails with it, and shows the log of the container, which is gone by then."

	| message |
	self assert: (self runWith: TCExampleFailingResource) failureCount equals: 3.
	message := [ self messageOf: (TCExampleSharedTest selector: #passes) ] ensure: [ TCExampleFailingResource reset ].
	self assert: (message includesSubstring: 'the container is prepared').
	self assert: (message lines count: [ :each | each = 'from the shared container' ]) equals: 1
]

{ #category : 'tests' }
TCContainerResourceTest >> testContainerOfASuite [

	| result ids |
	result := self runWith: TCExampleResource.
	self assert: result passedCount equals: 2.
	self assert: result failureCount equals: 1.
	ids := TCExampleSharedTest ids.
	self assert: ids asSet size equals: 1.
	self deny: (self isLeft: ids first).
	self runWith: TCExampleResource.
	self deny: TCExampleSharedTest ids first equals: ids first
]

{ #category : 'tests' }
TCContainerResourceTest >> testContainerOfAWholeRun [

	| id |
	self runWith: TCExampleRunResource.
	id := TCExampleSharedTest ids first.
	[
		self assert: (self isLeft: id).
		self runWith: TCExampleRunResource.
		self assert: TCExampleSharedTest ids asArray equals: {
				id.
				id.
				id } ] ensure: [ self sharedContainer stop ].
	self deny: (self isLeft: id)
]

{ #category : 'tests' }
TCContainerResourceTest >> testFailureShowsTheLog [

	| message |
	TCExampleSharedTest resource: TCExampleResource.
	message := [ self messageOf: (TCExampleSharedTest selector: #fails) ] ensure: [ TCExampleResource reset ].
	self assert: (message includesSubstring: 'on purpose').
	self assert: (message includesSubstring: 'from the shared container')
]

{ #category : 'tests' }
TCContainerResourceTest >> testSharedContainerRemovedByAnotherIsReplaced [
	"Docker no longer knows the container, and nobody told this image."

	| id |
	self runWith: TCExampleRunResource.
	id := TCExampleSharedTest ids first.
	TCSession current client removeContainer: id.
	[
		self assert: (self runWith: TCExampleRunResource) passedCount equals: 2.
		self deny: TCExampleSharedTest ids first equals: id ] ensure: [ self sharedContainer stop ]
]

{ #category : 'tests' }
TCContainerResourceTest >> testSharedContainerThatIsGoneIsReplaced [

	| id |
	self runWith: TCExampleRunResource.
	id := TCExampleSharedTest ids first.
	self sharedContainer stop.
	self runWith: TCExampleRunResource.
	self deny: TCExampleSharedTest ids first equals: id.
	self sharedContainer stop
]

{ #category : 'tests' }
TCContainerResourceTest >> testWithoutDocker [
	"Each test fails or is skipped, and the suite goes on."

	self withoutDockerSkipping: true do: [ self assert: (self runWith: TCExampleResource) skippedCount equals: 3 ].
	self withoutDockerSkipping: false do: [ self assert: (self runWith: TCExampleResource) errorCount equals: 3 ]
]

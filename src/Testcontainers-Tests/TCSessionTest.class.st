"
I test the end of a session: closed by hand, by an image that quits, or by the death of the image. Each of my tests has a session of its own, so the one of the image goes on.
"
Class {
	#name : 'TCSessionTest',
	#superclass : 'TestCase',
	#instVars : [
		'session'
	],
	#category : 'Testcontainers-Tests-Containers',
	#package : 'Testcontainers-Tests',
	#tag : 'Containers'
}

{ #category : 'helpers' }
TCSessionTest >> containersLeft [

	^ session client containersLabelled: session label
]

{ #category : 'helpers' }
TCSessionTest >> networksLeft [

	^ session client networksLabelled: session label
]

{ #category : 'running' }
TCSessionTest >> setUp [

	super setUp.
	session := TCSession new
]

{ #category : 'helpers' }
TCSessionTest >> startContainer [

	^ self within: [
			  (TCContainer image: TCTestImages alpine)
				  command: #( 'sleep' '600' );
				  start ]
]

{ #category : 'running' }
TCSessionTest >> tearDown [

	session close.
	super tearDown
]

{ #category : 'tests - closing' }
TCSessionTest >> testCloseRemovesEverything [

	| container network |
	network := TCNetwork new.
	container := self within: [
			             (TCContainer image: TCTestImages alpine)
				             command: #( 'sleep' '600' );
				             network: network;
				             start ].
	self assertCollection: self containersLeft hasSameElements: { container id }.
	self assertCollection: self networksLeft hasSameElements: { network id }.
	session close.
	self assertEmpty: self containersLeft.
	self assertEmpty: self networksLeft.
	self deny: container isStarted
]

{ #category : 'tests - closing' }
TCSessionTest >> testContainerAfterCloseStartsAnotherSession [

	self within: [
			session close.
			self deny: TCSession current identicalTo: session ]
]

{ #category : 'tests - closing' }
TCSessionTest >> testQuittingCloses [

	| container |
	container := self startContainer.
	self within: [ TCSession shutDown: true ].
	self deny: container isStarted.
	self assertEmpty: self containersLeft
]

{ #category : 'tests - reaper' }
TCSessionTest >> testReaperDisabled [

	self withSettings: [ :settings | settings reaperDisabled: true ] do: [
			self assert: self startContainer isRunning.
			self assert: session reaper isNil ]
]

{ #category : 'tests - reaper' }
TCSessionTest >> testReaperIsSharedByContainers [

	| reaper |
	self startContainer.
	reaper := session reaper.
	self assert: reaper isWatching.
	self startContainer.
	self assert: session reaper identicalTo: reaper
]

{ #category : 'tests - reaper' }
TCSessionTest >> testReaperRemovedByHandIsReplaced [

	| reaper |
	self startContainer.
	reaper := session reaper.
	reaper container stop.
	self startContainer.
	self deny: session reaper identicalTo: reaper.
	self assert: session reaper isWatching
]

{ #category : 'tests - reaper' }
TCSessionTest >> testReaperRemovesWhatADeadImageLeaves [
	"Ryuk sees the same as when the image dies: the connection closes."

	| deadline |
	self timeLimit: 2 minutes.
	self within: [
			(TCContainer image: TCTestImages alpine)
				command: #( 'sleep' '600' );
				network: TCNetwork new;
				start ].
	session reaper leave.
	deadline := TCDeadline after: 1 minute.
	[ (self containersLeft isEmpty and: [ self networksLeft isEmpty ]) or: [ deadline isOver ] ] whileFalse: [ 500 milliSeconds wait ].
	self assertEmpty: self containersLeft.
	self assertEmpty: self networksLeft
]

{ #category : 'tests - reaper' }
TCSessionTest >> testReaperThatCannotUseTheSocketOfDocker [
	"Nothing is started, and the message says how to go on."

	self withSettings: [ :settings | settings reaperSocketPath: '/no/docker.sock' ] do: [
			self
				should: [ self startContainer ]
				raise: TCReaperNotStarted
				whoseDescriptionIncludes: 'TESTCONTAINERS_RYUK_DISABLED=true'
				description: 'the way to do without Ryuk' ].
	self assertEmpty: self containersLeft.
	self assert: session reaper isNil
]

{ #category : 'tests - reaper' }
TCSessionTest >> testReaperThatLostItsConnectionGetsAnother [

	| reaper |
	self startContainer.
	reaper := session reaper.
	reaper leave.
	self startContainer.
	self assert: session reaper identicalTo: reaper.
	self assert: reaper isWatching
]

{ #category : 'tests - reaper' }
TCSessionTest >> testReaperWithoutItsImage [

	self
		withSettings: [ :settings | settings reaperImage: 'testcontainers/ryuk:0.0.0-none' ]
		do: [ self should: [ self startContainer ] raise: TCReaperNotStarted ].
	self assertEmpty: self containersLeft
]

{ #category : 'tests - closing' }
TCSessionTest >> testSavingChangesNothing [

	| container |
	container := self startContainer.
	self within: [
			TCSession
				shutDown: false;
				startUp: false.
			self assert: TCSession current identicalTo: session ].
	self assert: container isRunning
]

{ #category : 'tests - closing' }
TCSessionTest >> testStartingAgainForgets [
	"The containers are of the earlier run. Its Ryuk removes them, not this image."

	| container identifier |
	container := self startContainer.
	identifier := container id.
	[
		self within: [
				TCSession startUp: true.
				self deny: TCSession current identicalTo: session ].
		self deny: container isStarted.
		self assertEmpty: session containers.
		self assertCollection: self containersLeft hasSameElements: { identifier } ] ensure: [
		session client removeContainer: identifier ]
]

{ #category : 'helpers' }
TCSessionTest >> withSettings: aBlock do: anotherBlock [

	| settings |
	settings := TCSettings new.
	aBlock value: settings.
	^ TCSettings use: settings during: anotherBlock
]

{ #category : 'helpers' }
TCSessionTest >> within: aBlock [

	^ TCSession use: session during: aBlock
]

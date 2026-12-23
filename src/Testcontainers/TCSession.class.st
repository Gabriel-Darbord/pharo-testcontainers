"
I am one run of an image that uses containers. Everything I create carries a label with my id, and only what carries it is ever removed.

I end when the image quits: I remove what is left. When the image dies without quitting, Ryuk does it: see TCReaper. An image that was saved and is started again gets a new session, so it does not take the containers of the earlier run for its own.

	TCSession current close

ends the session by hand. The next container starts another one.
"
Class {
	#name : 'TCSession',
	#superclass : 'Object',
	#instVars : [
		'id',
		'client',
		'reaper',
		'containers',
		'networks',
		'sharedContainers',
		'mutex',
		'reaperMutex',
		'sharing'
	],
	#classInstVars : [
		'current'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

{ #category : 'accessing' }
TCSession class >> current [
	"Making a session can let another process run, which may have made one meanwhile."

	| new |
	current ifNotNil: [ ^ current ].
	new := self new.
	^ current ifNil: [ current := new ]
]

{ #category : 'private' }
TCSession class >> forget: aSession [
	"aSession is closed. The next container starts another one."

	current == aSession ifTrue: [ current := nil ]
]

{ #category : 'class initialization' }
TCSession class >> initialize [

	SessionManager default registerUserClassNamed: self name
]

{ #category : 'reporting' }
TCSession class >> report: aString [
	"Tell whoever watches the image what happens, when nothing went wrong that a test should know. The end of the line is in the text: no message for it is understood, and not deprecated, by each Transcript from Pharo 13 to 15."

	Transcript show: ('Testcontainers {1}{2}' format: {
				 aString.
				 OSPlatform current lineEnding })
]

{ #category : 'system startup' }
TCSession class >> shutDown: isImageQuitting [
	"Quitting does not wait for ever for a Docker that does not answer. Ryuk removes what is left."

	(isImageQuitting and: [ current isNotNil ]) ifFalse: [ ^ self ].
	[ current close ] valueWithin: 30 seconds onTimeout: [ current := nil ]
]

{ #category : 'system startup' }
TCSession class >> startUp: isImageStarting [
	"This message also arrives after the image was only saved: the session then goes on."

	(isImageStarting and: [ current isNotNil ]) ifFalse: [ ^ self ].
	current forget.
	current := nil
]

{ #category : 'accessing' }
TCSession class >> use: aSession during: aBlock [
	"For tests: aSession is the current one while aBlock runs."

	| previous |
	previous := current.
	current := aSession.
	^ aBlock ensure: [ current := previous ]
]

{ #category : 'registering' }
TCSession >> addContainer: aContainer [

	mutex critical: [ containers add: aContainer ]
]

{ #category : 'registering' }
TCSession >> addNetwork: aNetwork [

	mutex critical: [ networks add: aNetwork ]
]

{ #category : 'accessing' }
TCSession >> client [

	^ client ifNil: [ client := TCDockerClient new ]
]

{ #category : 'accessing' }
TCSession >> client: aDockerClient [

	client := aDockerClient
]

{ #category : 'operations' }
TCSession >> close [
	"Remove everything the session created. What cannot be removed does not stop the rest: Ryuk tries again when it sees the connection closed."

	self containers do: [ :each | self tryTo: [ each stop ] ].
	self networks do: [ :each | self tryTo: [ each remove ] ].
	reaper ifNotNil: [ reaper leave ].
	reaper := nil.
	sharedContainers removeAll.
	self class forget: self
]

{ #category : 'operations' }
TCSession >> complete: aBlock [
	"Evaluate aBlock up to its end, even when the process that asks for it is terminated or interrupted by the time limit of a test. Otherwise a container could be created whose identifier nobody received.

	The helper process starts outside of the execution environment of the test, because SUnit terminates the processes a test leaves behind."

	| done result failure |
	done := Semaphore new.
	DefaultExecutionEnvironment beActiveDuring: [
			[
				[ result := aBlock value ]
					on: Error
					do: [ :error | failure := error ].
				done signal ] forkAt: Processor activePriority named: 'Testcontainers' ].
	done wait.
	failure ifNotNil: [ failure signal ].
	^ result
]

{ #category : 'accessing' }
TCSession >> containers [

	^ mutex critical: [ containers copy ]
]

{ #category : 'operations' }
TCSession >> forget [
	"The image was saved with me and is started again. What I created belongs to the earlier run: nothing in this image may use or remove it."

	containers , networks do: [ :each | each forget ].
	containers removeAll.
	networks removeAll.
	sharedContainers removeAll.
	reaper := nil
]

{ #category : 'accessing' }
TCSession >> id [

	^ id
]

{ #category : 'initialization' }
TCSession >> initialize [

	super initialize.
	id := UUID new asString.
	containers := OrderedCollection new.
	networks := OrderedCollection new.
	sharedContainers := Dictionary new.
	mutex := Mutex new.
	reaperMutex := Mutex new.
	sharing := Mutex new
]

{ #category : 'accessing' }
TCSession >> label [
	"The label only this session has, as Docker and Ryuk write it."

	^ 'org.testcontainers.session-id=' , id
]

{ #category : 'accessing' }
TCSession >> labels [
	"What is put on everything this session creates. The names are the ones of the Testcontainers projects."

	^ {
		  ('org.testcontainers' -> 'true').
		  ('org.testcontainers.lang' -> 'pharo').
		  ('org.testcontainers.session-id' -> id) } asDictionary
]

{ #category : 'accessing' }
TCSession >> networks [

	^ mutex critical: [ networks copy ]
]

{ #category : 'operations' }
TCSession >> prepare [
	"Called before anything is created. Signal TCDockerUnavailable when there is no Docker, and TCReaperNotStarted when nothing would clean up after the death of this image."

	self client version.
	TCSettings current reaperDisabled ifFalse: [ self complete: [ reaperMutex critical: [ self startReaper ] ] ]
]

{ #category : 'accessing' }
TCSession >> reaper [
	"The one that cleans up after this image, or nil before the first container and when the settings say to do without."

	^ reaper
]

{ #category : 'registering' }
TCSession >> removeContainer: aContainer [

	mutex critical: [ containers remove: aContainer ifAbsent: [ ] ]
]

{ #category : 'registering' }
TCSession >> removeNetwork: aNetwork [

	mutex critical: [ networks remove: aNetwork ifAbsent: [ ] ]
]

{ #category : 'accessing' }
TCSession >> sharedContainerFor: aKey ifAbsentPut: aBlock [
	"The container that lasts the whole run under aKey. aBlock starts it, the first time or when it ended since. A second process that asks for it waits until it is there."

	^ sharing critical: [
			  | container |
			  container := sharedContainers at: aKey ifAbsent: [ nil ].
			  (container isNotNil and: [ container isRunning ]) ifFalse: [
					  container ifNotNil: [ container stop ].
					  container := sharedContainers at: aKey put: aBlock value ].
			  container ]
]

{ #category : 'private' }
TCSession >> startReaper [
	"One Ryuk is enough for the session. When it was removed by hand, another one takes over."

	(reaper isNotNil and: [ reaper isWatching or: [ reaper watchAgain ] ]) ifTrue: [ ^ self ].
	reaper := nil.
	reaper := TCReaper new
		          session: self;
		          start;
		          yourself
]

{ #category : 'private' }
TCSession >> tryTo: aBlock [

	aBlock
		on: TCError
		do: [ :error | self class report: 'could not clean up: ' , error messageText ]
]

"
I send a request again when no answer comes, because a request can get lost while a service starts. The earlier requests stay open meanwhile, because a service can also be slow. So a lost request does not cost the whole time, and a slow answer is not given up.

The first request has five seconds before I send another one. After each silence I wait twice as long. The block of the request is evaluated in a process of its own each time, and answers nil when the request failed. I end all these processes when I am done.

	TCRepeatedRequest new
		request: [ ZnClient new ifFail: [ nil ]; get: 'http://localhost:8080/health'; response ];
		onSilence: [ :seconds | Transcript showln: 'no answer after ' , seconds asString , ' seconds' ];
		isAnsweredWithin: 60 by: [ :response | response isSuccess ]
"
Class {
	#name : 'TCRepeatedRequest',
	#superclass : 'Object',
	#instVars : [
		'request',
		'silence',
		'patience',
		'outcomes',
		'arrivals',
		'processes',
		'open'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

{ #category : 'initialization' }
TCRepeatedRequest >> initialize [

	super initialize.
	silence := [ :seconds |  ].
	patience := 5.
	outcomes := SharedQueue new.
	arrivals := Semaphore new.
	processes := OrderedCollection new.
	open := 0
]

{ #category : 'operations' }
TCRepeatedRequest >> isAnsweredWithin: seconds by: aBlock [
	"Answer whether aBlock accepts an answer that comes in time. An answer that it refuses ends me only when no other request is open: a busy service can refuse the second request and still work on the first one."

	^ [ self repeatFor: seconds until: aBlock ] ensure: [ processes do: [ :each | each terminate ] ]
]

{ #category : 'private' }
TCRepeatedRequest >> isNextAcceptedBy: aBlock [

	open := open - 1.
	^ outcomes next ifNil: [ false ] ifNotNil: [ :answer | aBlock value: answer ]
]

{ #category : 'private' }
TCRepeatedRequest >> isSilentFor: seconds [

	^ arrivals waitTimeoutMilliseconds: (seconds * 1000) ceiling
]

{ #category : 'accessing' }
TCRepeatedRequest >> onSilence: aBlock [
	"aBlock receives how many seconds passed since the first request. It is evaluated each time I stop waiting for the last one."

	silence := aBlock
]

{ #category : 'accessing' }
TCRepeatedRequest >> patience: seconds [
	"How long the first request may be silent before I send another one."

	patience := seconds
]

{ #category : 'private' }
TCRepeatedRequest >> repeatFor: seconds until: aBlock [
	"The pause that lasts until the time is over is the last one, also when it ends a moment early."

	| deadline pause left |
	deadline := TCDeadline after: seconds seconds.
	pause := patience.
	[ (left := deadline secondsLeft) > 0 ] whileTrue: [
			self send.
			(self isSilentFor: (pause min: left))
				ifTrue: [
						silence value: (seconds - deadline secondsLeft) rounded.
						pause >= left ifTrue: [ ^ false ].
						pause := pause * 2 ]
				ifFalse: [
						(self isNextAcceptedBy: aBlock) ifTrue: [ ^ true ].
						open = 0 ifTrue: [ ^ false ].
						100 milliSeconds wait ] ].
	^ false
]

{ #category : 'accessing' }
TCRepeatedRequest >> request: aBlock [
	"aBlock sends the request once. It answers what came, or nil when the request failed."

	request := aBlock
]

{ #category : 'private' }
TCRepeatedRequest >> send [
	"The process is known before it runs, so that it is ended whatever happens."

	| process |
	process := [
		           outcomes nextPut: request value.
		           arrivals signal ] newProcess.
	processes add: process.
	open := open + 1.
	process resume
]

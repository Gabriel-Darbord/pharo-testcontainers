"
I am the place where Docker listens, and I open connections to it. My subclasses are the kinds of places: a Unix socket or a TCP port. My origin says where my address was found, for the messages of errors.

	TCDockerHost current.
	TCDockerHost url: 'tcp://192.168.1.10:2375' origin: 'an example'
"
Class {
	#name : 'TCDockerHost',
	#superclass : 'Object',
	#instVars : [
		'url',
		'origin'
	],
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'accessing' }
TCDockerHost class >> current [
	"The Docker the docker command would talk to."

	^ TCDockerHostFinder new find
]

{ #category : 'accessing' }
TCDockerHost class >> schemes [
	"The beginnings of the addresses I stand for."

	^ #(  )
]

{ #category : 'signaling' }
TCDockerHost class >> signalNoHostFor: aString origin: anotherString [

	^ TCDockerNotFound signal: (String streamContents: [ :stream |
				   stream << 'The address of Docker is ' << aString << ', from ' << anotherString
				   <<
				   ', and this library cannot connect to it. It connects to addresses such as unix:///var/run/docker.sock and tcp://192.168.1.10:2375. Set DOCKER_HOST to one like these.' ])
]

{ #category : 'instance creation' }
TCDockerHost class >> url: aString origin: anotherString [

	| hostClass scheme host |
	scheme := aString copyUpTo: $:.
	hostClass := self allSubclasses
		             detect: [ :each | each schemes includes: scheme ]
		             ifNone: [ ^ self signalNoHostFor: aString origin: anotherString ].
	host := hostClass new
		        url: aString;
		        origin: anotherString;
		        yourself.
	^ host isComplete
		  ifTrue: [ host ]
		  ifFalse: [ self signalNoHostFor: aString origin: anotherString ]
]

{ #category : 'accessing' }
TCDockerHost >> containerHost [
	"The address under which this image reaches the ports of containers."

	^ self subclassResponsibility
]

{ #category : 'testing' }
TCDockerHost >> isComplete [
	"Whether my address says all that is needed to connect."

	^ true
]

{ #category : 'private' }
TCDockerHost >> newConnectingSocket [

	^ self subclassResponsibility
]

{ #category : 'connecting' }
TCDockerHost >> openStreamWithin: seconds [
	"Answer a binary stream on a new connection."

	| socket |
	socket := self newConnectingSocket.
	[
		socket
			waitForConnectionFor: seconds
			ifClosed: [ self signalRefusalOf: socket ]
			ifTimedOut: [ self signalNotAnsweringAfter: seconds ] ] ifCurtailed: [ socket destroy ].
	^ ZdcSocketStream on: socket
]

{ #category : 'accessing' }
TCDockerHost >> origin [

	^ origin
]

{ #category : 'accessing' }
TCDockerHost >> origin: aString [

	origin := aString
]

{ #category : 'printing' }
TCDockerHost >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: url;
		nextPut: $)
]

{ #category : 'accessing' }
TCDockerHost >> reaperSocketPath [
	"The path of the socket of Docker as Docker itself sees it, to give it to Ryuk."

	^ '/var/run/docker.sock'
]

{ #category : 'signaling' }
TCDockerHost >> signalNotAnswering: aReason [

	^ TCDockerNotAnswering signal: (String streamContents: [ :stream |
				   stream << aReason << ' at ' << url << ', the address from ' << origin
				   <<
				   '. Docker may still be starting, or be blocked. See whether `docker version` answers, and start Docker again if it does not.' ])
]

{ #category : 'signaling' }
TCDockerHost >> signalNotAnsweringAfter: seconds [

	^ self signalNotAnswering:
		  (String streamContents: [ :stream | stream << 'Docker did not answer within ' << seconds asString << ' seconds' ])
]

{ #category : 'signaling' }
TCDockerHost >> signalNotDockerBecause: aReason [

	^ self signalNotAnswering: ('What listens there did not answer as Docker does ({1})' format: { aReason })
]

{ #category : 'signaling' }
TCDockerHost >> signalNotFound: aReason [

	^ TCDockerNotFound signal: (String streamContents: [ :stream |
				   stream << 'There is no Docker at ' << url << ', the address from ' << origin << ': ' << aReason
				   << '. Start Docker, or set DOCKER_HOST to the address where it listens.' ])
]

{ #category : 'signaling' }
TCDockerHost >> signalNotSpeakingHttp [

	^ self signalNotAnswering: 'What listens there closed the connection or did not answer as Docker does'
]

{ #category : 'signaling' }
TCDockerHost >> signalRefusalOf: aSocket [

	^ self signalNotFound: aSocket socketErrorMessage
]

{ #category : 'accessing' }
TCDockerHost >> url [

	^ url
]

{ #category : 'accessing' }
TCDockerHost >> url: aString [

	url := aString
]

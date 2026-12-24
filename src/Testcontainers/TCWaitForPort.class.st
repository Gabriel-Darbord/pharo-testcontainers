"
I wait until a port of a container accepts connections.

Docker itself listens on the port of the host as soon as the container is started, before the service in it does. It then accepts a connection and closes it at once. So I look whether the connection stays open.

	container waitFor: (TCWaitForPort on: 5432)
"
Class {
	#name : 'TCWaitForPort',
	#superclass : 'TCWait',
	#instVars : [
		'port'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

{ #category : 'instance creation' }
TCWaitForPort class >> on: aPort [

	^ self new
		  port: aPort;
		  yourself
]

{ #category : 'accessing' }
TCWaitForPort >> description [

	^ 'connections to be accepted on its port ' , port asString
]

{ #category : 'testing' }
TCWaitForPort >> isMetBy: aContainer within: seconds [
	"Docker accepts a connection before the service does, and closes it a moment later, or later than that on a busy machine. So the container has the last word. When it cannot say what listens in it, a connection has to stay open for longer."

	| hostPort |
	hostPort := aContainer portFor: port ifAbsent: [ ^ false ].
	(self
		 isOpenOn: aContainer host
		 port: hostPort
		 within: seconds
		 after: 0.1) ifFalse: [ ^ false ].
	^ (self listenersIn: aContainer)
		  ifNil: [
				  self
					  isOpenOn: aContainer host
					  port: hostPort
					  within: seconds
					  after: 1 ]
		  ifNotNil: [ :listeners |
				  (listeners anySatisfy: [ :each | self isReachedAt: each ]) or: [
					  self notYet: 'nothing in the container listens to the outside on this port' ] ]
]

{ #category : 'private' }
TCWaitForPort >> isOpenOn: aHost port: aPort within: seconds after: aNumber [
	"Answer whether a connection is still open after that many seconds, or brought data before."

	| socket |
	socket := Socket newTCP.
	^ [
		  socket connectNonBlockingTo: (NetNameResolver addressForName: aHost timeout: 10) port: aPort.
		  socket
			  waitForConnectionFor: seconds
			  ifClosed: [ ^ self notYet: 'the connection was refused' ]
			  ifTimedOut: [ ^ self notYet: 'nothing accepted the connection' ].
		  socket waitForDataFor: aNumber ifClosed: [ ^ self notYet: 'the connection was closed at once' ] ifTimedOut: [ ].
		  true ] ensure: [ socket destroy ]
]

{ #category : 'private' }
TCWaitForPort >> isReachedAt: anAddress [
	"The address is written as in /proc/net/tcp: 00000000:1538 is the port 5432 on all addresses. Docker does not reach what listens on 127.0.0.1 or ::1 in the container. My port may be written '5432/tcp'."

	| parts |
	parts := anAddress substrings: ':'.
	^ (Integer readFrom: parts last base: 16) = (port asString copyUpTo: $/) asInteger and: [
		  (#( '0100007F' '00000000000000000000000001000000' ) includes: parts first) not ]
]

{ #category : 'private' }
TCWaitForPort >> listenersIn: aContainer [
	"The addresses that are listened to in the container, or nil when its image has no program to read them. Linux writes the state 0A for such a socket."

	| lines |
	lines := [ (aContainer run: #( 'cat' '/proc/net/tcp' '/proc/net/tcp6' )) log lines ]
		         on: TCDockerError
		         do: [ ^ nil ].
	(lines anySatisfy: [ :each | each includesSubstring: 'local_address' ]) ifFalse: [ ^ nil ].
	^ (lines collect: [ :each | each substrings ])
		  select: [ :fields | fields size > 3 and: [ fields fourth = '0A' ] ]
		  thenCollect: [ :fields | fields second ]
]

{ #category : 'initialization' }
TCWaitForPort >> port: aPort [

	port := aPort
]

{ #category : 'initialization' }
TCWaitForPort >> prepare: aContainer [

	aContainer exposePort: port
]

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

	| hostPort |
	hostPort := aContainer portFor: port ifAbsent: [ ^ false ].
	^ self staysOpenOn: aContainer host port: hostPort within: seconds
]

{ #category : 'initialization' }
TCWaitForPort >> port: aPort [

	port := aPort
]

{ #category : 'initialization' }
TCWaitForPort >> prepare: aContainer [

	aContainer exposePort: port
]

{ #category : 'private' }
TCWaitForPort >> staysOpenOn: aHost port: aPort within: seconds [
	"When nothing listens in the container, the connection Docker accepted is closed in about a millisecond."

	| socket |
	socket := Socket newTCP.
	^ [
		  socket connectNonBlockingTo: (NetNameResolver addressForName: aHost timeout: 10) port: aPort.
		  socket
			  waitForConnectionFor: seconds
			  ifClosed: [ ^ self notYet: 'the connection was refused' ]
			  ifTimedOut: [ ^ self notYet: 'nothing accepted the connection' ].
		  socket waitForDataFor: 0.1 ifClosed: [ ^ self notYet: 'the connection was closed at once' ] ifTimedOut: [ ].
		  true ] ensure: [ socket destroy ]
]

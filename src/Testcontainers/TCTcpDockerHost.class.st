"
I am a Docker that listens on a TCP port, without TLS.

	TCDockerHost url: 'tcp://192.168.1.10:2375' origin: 'an example'
"
Class {
	#name : 'TCTcpDockerHost',
	#superclass : 'TCDockerHost',
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'accessing' }
TCTcpDockerHost class >> schemes [

	^ #( 'tcp' 'http' )
]

{ #category : 'accessing' }
TCTcpDockerHost >> containerHost [

	^ url asZnUrl host
]

{ #category : 'testing' }
TCTcpDockerHost >> isComplete [
	"Pharo 13 signals a DomainError for a port that is too large."

	^ [ (url includesSubstring: '://') and: [ self containerHost isNotNil ] ]
		  on: ZnPortNotANumber , DomainError
		  do: [ false ]
]

{ #category : 'private' }
TCTcpDockerHost >> newConnectingSocket [

	| address |
	address := [ NetNameResolver addressForName: self containerHost timeout: 10 ]
		           on: NameLookupFailure
		           do: [ :error | self signalNotFound: 'no address has this name' ].
	^ Socket newTCP
		  connectNonBlockingTo: address port: self port;
		  yourself
]

{ #category : 'accessing' }
TCTcpDockerHost >> port [

	^ url asZnUrl port ifNil: [ 2375 ]
]

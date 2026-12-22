"
I am a Docker that listens on a Unix socket, as it does by default.

The class Socket of Pharo does not offer Unix sockets, but the plugin of the virtual machine below it does: it resolves the path of a socket to an address, and connects to that address as to any other. So I need no native library, and the image stays responsive while I wait.

	TCDockerHost url: 'unix:///var/run/docker.sock' origin: 'an example'
"
Class {
	#name : 'TCUnixDockerHost',
	#superclass : 'TCDockerHost',
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'accessing' }
TCUnixDockerHost class >> schemes [

	^ #( 'unix' )
]

{ #category : 'accessing' }
TCUnixDockerHost >> containerHost [

	^ '127.0.0.1'
]

{ #category : 'private' }
TCUnixDockerHost >> newConnectingSocket [

	self path asFileReference exists ifFalse: [ self signalNotFound: 'there is no such file' ].
	^ (Socket newTCP: SocketAddressInformation addressFamilyLocal)
		  connectNonBlockingTo: self socketAddress;
		  yourself
]

{ #category : 'accessing' }
TCUnixDockerHost >> path [

	^ url withoutPrefix: 'unix://'
]

{ #category : 'accessing' }
TCUnixDockerHost >> reaperSocketPath [
	"On macOS and with Docker Desktop, Docker runs in a virtual machine, where its socket has the default path. The path on this side means nothing there."

	^ (OSPlatform current isMacOS or: [ self path includesSubstring: '.docker/desktop' ])
		  ifTrue: [ super reaperSocketPath ]
		  ifFalse: [ self path ]
]

{ #category : 'signaling' }
TCUnixDockerHost >> signalRefusalOf: aSocket [
	"13 is EACCES, on Linux as on macOS."

	aSocket socketError = 13 ifFalse: [ ^ super signalRefusalOf: aSocket ].
	^ TCDockerNotFound signal: (String streamContents: [ :stream |
				   stream << 'This user may not open the socket of Docker, ' << url << ', the address from ' << origin
				   << '. On Linux, add the user to the group docker, log in again, and start the image again.' ])
]

{ #category : 'private' }
TCUnixDockerHost >> socketAddress [
	"The resolver of the plugin takes the path as the name of a service. It reads the path as a C string but does not end it, so the null character has to be there."

	| service |
	service := (self path utf8Encoded copyWith: 0) asString.
	Socket initializeNetwork.
	^ NetNameResolver resolverMutex critical: [
			  [
				  NetNameResolver
					  primGetAddressInfoHost: ''
					  service: service
					  flags: 0
					  family: SocketAddressInformation addressFamilyLocal
					  type: SocketAddressInformation socketTypeStream
					  protocol: SocketAddressInformation protocolUnspecified ]
				  on: PrimitiveFailed
				  do: [
						  self signalNotFound:
							  'the virtual machine takes no address from this path. It has to be the path of a socket, and a short one: on Linux, less than 64 characters. A symbolic link gives a long path a short name' ].
			  (SocketAddress new: NetNameResolver primGetAddressInfoSize) in: [ :address |
					  NetNameResolver primGetAddressInfoResult: address.
					  address ] ]
]

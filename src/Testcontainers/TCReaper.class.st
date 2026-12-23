"
I am the Ryuk of a session. Ryuk is a container of the Testcontainers projects. It keeps a connection to this image, on which it was told the label of the session. When the connection closes, for whatever reason, it waits ten seconds, removes everything with that label, and removes itself.

	TCSession current prepare; reaper
"
Class {
	#name : 'TCReaper',
	#superclass : 'Object',
	#instVars : [
		'session',
		'container',
		'stream'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

{ #category : 'private' }
TCReaper >> connect [
	"Tell the label to Ryuk, which acknowledges it. Answer whether it did."

	self leave.
	^ [
		  stream := ZdcSocketStream openConnectionToHostNamed: container host port: (container portFor: self port).
		  stream
			  nextPutAll: 'label=' utf8Encoded;
			  nextPutAll: session label utf8Encoded;
			  nextPut: Character lf asInteger;
			  flush.
		  (stream upTo: Character lf asInteger) = 'ACK' utf8Encoded ]
		  on: NetworkError
		  do: [ false ]
]

{ #category : 'private' }
TCReaper >> connectWithin: aDuration [
	"The port of the host can lead to Ryuk a moment later than Ryuk listens."

	| deadline |
	deadline := TCDeadline in: aDuration.
	[ self connect ] whileFalse: [
			deadline isOver ifTrue: [ TCError signal: 'Ryuk did not answer on ' , (container addressFor: self port) ].
			100 milliSeconds wait ]
]

{ #category : 'accessing' }
TCReaper >> container [

	^ container
]

{ #category : 'testing' }
TCReaper >> isWatching [
	"Whether Ryuk still holds the connection. It never closes it by itself, so a closed one means that Ryuk is gone. A socket only notices that when it looks for data, as #atEnd does."

	^ stream isNotNil and: [ stream atEnd not ]
]

{ #category : 'operations' }
TCReaper >> leave [
	"Close the connection. Ryuk then looks for what is left of the session, removes it and ends."

	stream ifNil: [ ^ self ].
	[ stream close ]
		on: NetworkError
		do: [ "It was closed already." ].
	stream := nil
]

{ #category : 'private' }
TCReaper >> newContainer [
	"Ryuk removes its own container when it ends, through AutoRemove. The label ryuk tells every Ryuk to leave this container alone."

	| settings |
	settings := TCSettings current.
	^ (TCContainer image: settings reaperImage)
		  exposePort: self port;
		  mount: (settings reaperSocketPath ifNil: [ session client host reaperSocketPath ]) at: '/var/run/docker.sock';
		  customize: [ :request |
				  request at: 'Labels' put: { ('org.testcontainers.ryuk' -> 'true') } asDictionary.
				  (request at: 'HostConfig')
					  at: 'AutoRemove' put: true;
					  at: 'Privileged' put: settings reaperPrivileged ];
		  waitForLog: 'Started';
		  yourself
]

{ #category : 'private' }
TCReaper >> port [

	^ 8080
]

{ #category : 'private' }
TCReaper >> removeContainer [

	self leave.
	[ container stop ]
		on: TCError
		do: [ :error | self traceCr: 'Testcontainers could not remove Ryuk: ' , error messageText ]
]

{ #category : 'accessing' }
TCReaper >> session: aSession [

	session := aSession
]

{ #category : 'signaling' }
TCReaper >> signalNotStartedBecause: aReason [

	^ TCReaperNotStarted signal: (String streamContents: [ :text |
				   text
					   << 'Ryuk, the container that removes the others when this image dies, did not start. ';
					   << aReason;
					   lf;
					   <<
						   'Where Docker lets no container use its socket, set TESTCONTAINERS_RYUK_PRIVILEGED=true, or give the path of the socket on the machine of Docker in TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE. To go on without Ryuk, set TESTCONTAINERS_RYUK_DISABLED=true: containers then stay when the image dies without quitting.' ])
]

{ #category : 'operations' }
TCReaper >> start [
	"Return once Ryuk knows the label of the session. From then on, whatever happens to this image, what has that label is removed. Without Docker, that is what the error says, not that Ryuk did not start."

	[
		[
			self startContainer.
			self connectWithin: 10 seconds ]
			on: TCError - TCDockerUnavailable
			do: [ :error | self signalNotStartedBecause: error messageText ] ] ifCurtailed: [ self removeContainer ]
]

{ #category : 'private' }
TCReaper >> startContainer [
	"The container of Ryuk belongs to a session of its own. With the label of the session it watches, it would remove itself before the others."

	container := self newContainer.
	container startIn: (TCSession new
			 client: session client;
			 yourself)
]

{ #category : 'operations' }
TCReaper >> watchAgain [
	"Connect once more to a Ryuk whose connection was lost. Answer whether it is still there."

	^ container isNotNil and: [
			  [ self connect ]
				  on: TCError
				  do: [ false ] ]
]

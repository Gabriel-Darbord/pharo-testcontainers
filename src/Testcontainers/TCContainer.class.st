"
I am a container: first its description, then, once started, the running container.

	| web |
	web := (TCContainer image: 'nginx:1.31.11-alpine')
		exposePort: 80;
		copy: 'hello' to: '/usr/share/nginx/html/index.html';
		waitForHttp: '/' onPort: 80;
		start.
	('http://' , (web addressFor: 80)) asZnUrl retrieveContents.
	web stop

Docker chooses my name and my ports on the host, so that two runs never meet.

A container started in a test is removed at the end of the test. One started elsewhere lives until it is stopped or the image quits.

What I have no message for is reached with #customize:, whose block receives the request sent to Docker:

	container customize: [ :request | (request at: 'HostConfig') at: 'ShmSize' put: 268435456 ]
"
Class {
	#name : 'TCContainer',
	#superclass : 'Object',
	#instVars : [
		'image',
		'command',
		'entrypoint',
		'environment',
		'exposedPorts',
		'labels',
		'files',
		'mounts',
		'networks',
		'waits',
		'customizations',
		'session',
		'id',
		'ports',
		'isWanted',
		'lifeCycle',
		'timeLimit',
		'starting'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

{ #category : 'instance creation' }
TCContainer class >> image: aName [
	"The name has a tag, as in 'redis:8.12.2', or a digest: Docker would else take the tag latest, and a test would change by itself from one day to the next."

	^ self new
		  image: aName;
		  yourself
]

{ #category : 'accessing' }
TCContainer >> addressFor: aPort [
	"The host and the port together, as in '127.0.0.1:55001'."

	^ String streamContents: [ :stream | stream << self host << ':' << (self portFor: aPort) asString ]
]

{ #category : 'private' }
TCContainer >> beLeftAloneByRyuk [
	"For the container of Ryuk only: no Ryuk removes a container with this label."

	labels at: 'org.testcontainers.ryuk' put: 'true'
]

{ #category : 'private' }
TCContainer >> bytesOf: aFileReference [

	^ aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'private' }
TCContainer >> client [

	^ session ifNil: [ self signalNotStarted ] ifNotNil: [ session client ]
]

{ #category : 'describing' }
TCContainer >> command: aCommand [
	"What the container runs in place of the command of its image: a collection with the program and its arguments, or a string that a shell of the container reads."

	command := self commandFrom: aCommand
]

{ #category : 'private' }
TCContainer >> commandFrom: aCommand [

	^ aCommand isString
		  ifTrue: [
				  {
					  '/bin/sh'.
					  '-c'.
					  aCommand } ]
		  ifFalse: [ aCommand asArray ]
]

{ #category : 'accessing' }
TCContainer >> contentsOfFile: aPath [
	"The bytes of a file of the container. This needs no program in the container, not even a shell."

	^ TCArchive firstFileIn: (self client archiveOf: aPath inContainer: self id)
]

{ #category : 'describing' }
TCContainer >> copy: contents to: aPath [
	"Put a file in the container before it starts. The contents are a string, written in UTF-8, or bytes. The path starts from the root of the container."

	self copy: contents to: aPath mode: 8r644
]

{ #category : 'describing' }
TCContainer >> copy: contents to: aPath mode: anInteger [
	"The mode is the one of chmod, as in 8r755 for a program. A second copy to the same path replaces the first."

	files at: aPath put: {
			(contents isString
				 ifTrue: [ contents utf8Encoded ]
				 ifFalse: [ contents asByteArray ]).
			anInteger }
]

{ #category : 'describing' }
TCContainer >> copyFile: aFileReference to: aPath [
	"Put a file of this machine in the container before it starts, or a directory with all that is in it."

	| root |
	root := aFileReference asFileReference.
	root isDirectory ifFalse: [ ^ self copy: (self bytesOf: root) to: aPath ].
	root allFiles do: [ :each | self copy: (self bytesOf: each) to: ('/' join: { aPath } , (each relativeTo: root) segments) ]
]

{ #category : 'private' }
TCContainer >> copyFiles [

	| archive |
	files ifEmpty: [ ^ self ].
	archive := TCArchive new.
	files keysAndValuesDo: [ :path :each | archive add: each first at: path mode: each second ].
	self client copyArchive: archive contents toContainer: self id
]

{ #category : 'private' }
TCContainer >> create [
	"A container is created or not, never in between: see TCSession>>#complete:. When nobody wants it any more, nothing is created. The blocks of the user are evaluated before, in the process of the user, so that a debugger or SUnit receives what they signal."

	| description |
	networks keysDo: [ :each | each joinedBy: self in: session ].
	description := self description.
	session complete: [
			lifeCycle critical: [
					isWanted ifTrue: [
							id := self client createContainer: description.
							session addContainer: self ] ] ]
]

{ #category : 'describing' }
TCContainer >> customize: aBlock [
	"Change the request sent to Docker to create the container, for what has no message here. aBlock receives it as dictionaries, with the names of the API of Docker. It cannot give a reserved label: see #labelAt:put:."

	customizations add: aBlock
]

{ #category : 'private' }
TCContainer >> description [
	"The labels come last, so that nothing can take the one of the session away."

	| request customized |
	request := {
		           ('Image' -> image).
		           ('Env'
		            ->
		            (environment associations collect: [ :each |
			             String streamContents: [ :stream | stream << each key << '=' << each value ] ])).
		           ('ExposedPorts' -> (self portsWith: [ Dictionary new ])).
		           ('HostConfig' -> self hostDescription).
		           ('NetworkingConfig' -> self networkingDescription) } asDictionary.
	command ifNotNil: [ request at: 'Cmd' put: command ].
	entrypoint ifNotNil: [ request at: 'Entrypoint' put: entrypoint ].
	customizations do: [ :each | each value: request ].
	customized := self takeLabelsFrom: request.
	customized keysDo: [ :each | self refuseReservedLabel: each ].
	request at: 'Labels' put: (customized
			 addAll: labels;
			 addAll: session labels;
			 yourself).
	^ request
]

{ #category : 'accessing' }
TCContainer >> details [
	"What `docker inspect` shows about the container now."

	^ self client detailsOfContainer: self id
]

{ #category : 'private' }
TCContainer >> effectiveWaits [

	waits ifNotEmpty: [ ^ waits ].
	^ exposedPorts select: [ :each | each endsWith: '/tcp' ] thenCollect: [ :each | TCWaitForPort on: each ]
]

{ #category : 'accessing' }
TCContainer >> endOfLog [
	"The last lines of the log, for the message of an error."

	| lines |
	lines := (self lastLinesOfLog: 20) contents trimRight.
	^ String streamContents: [ :stream |
			  lines ifEmpty: [ stream << 'The log of ' << image << ' is empty.' ] ifNotEmpty: [
					  (stream << 'The last lines of the log of ' << image)
						  << ':';
						  lf;
						  << lines ] ]
]

{ #category : 'describing' }
TCContainer >> entrypoint: aCommand [

	entrypoint := self commandFrom: aCommand
]

{ #category : 'describing' }
TCContainer >> environmentAt: aName put: aValue [

	environment at: aName put: aValue asString
]

{ #category : 'describing' }
TCContainer >> exposePort: aPort [
	"Make a port of the container reachable from this image. Docker chooses the port of the host, which #portFor: answers. A number is a TCP port; others are written '53/udp'."

	| key |
	key := self keyOfPort: aPort.
	(exposedPorts includes: key) ifFalse: [ exposedPorts add: key ]
]

{ #category : 'operations' }
TCContainer >> forget [
	"The container belonged to an earlier run of the image, or is removed."

	id := nil.
	ports := nil
]

{ #category : 'accessing' }
TCContainer >> host [
	"The name or address under which this image reaches the container."

	^ TCSettings current containerHost ifNil: [
			  self id.
			  self client host containerHost ]
]

{ #category : 'private' }
TCContainer >> hostDescription [
	"Docker chooses the ports of the host among some that no other program has."

	| range description |
	range := TCHostPorts new freeRangeFor: exposedPorts size.
	description := {
		               ('PortBindings' -> (self portsWith: [
				                 { { ('HostPort' -> ('{1}-{2}' format: {
						                   range first.
						                   range last })) } asDictionary } ])).
		               ('Mounts' -> mounts asArray) } asDictionary.
	networks ifNotEmpty: [ description at: 'NetworkMode' put: networks keys first id ].
	^ description
]

{ #category : 'accessing' }
TCContainer >> id [
	"The identifier Docker gave to the container."

	^ id ifNil: [ self signalNotStarted ]
]

{ #category : 'accessing' }
TCContainer >> image [

	^ image
]

{ #category : 'describing' }
TCContainer >> image: aName [
	"A colon before the last slash belongs to the address of a registry."

	((aName substrings: '/') last includesAny: ':@') ifFalse: [
			TCError signal: (String streamContents: [ :stream |
					 stream << 'The image ' << aName << ' has no tag and no digest. Say which version the tests are for, as in ' << aName
					 << ':1.0.' ]) ].
	image := aName
]

{ #category : 'initialization' }
TCContainer >> initialize [

	super initialize.
	environment := OrderedDictionary new.
	exposedPorts := OrderedCollection new.
	labels := OrderedDictionary new.
	files := OrderedDictionary new.
	mounts := OrderedCollection new.
	networks := OrderedDictionary new.
	waits := OrderedCollection new.
	customizations := OrderedCollection new.
	timeLimit := 1 minute.
	isWanted := false.
	starting := Mutex new.
	lifeCycle := Mutex new
]

{ #category : 'testing' }
TCContainer >> isRunning [
	"A container that somebody else removed does not run."

	^ id isNotNil and: [
			  [ (self details at: 'State') at: 'Running' ]
				  on: TCDockerError
				  do: [ :error |
						  error isNotFound
							  ifTrue: [ false ]
							  ifFalse: [ error pass ] ] ]
]

{ #category : 'testing' }
TCContainer >> isStarted [
	"Whether the container exists. The program in it may have ended: see #isRunning."

	^ id isNotNil
]

{ #category : 'private' }
TCContainer >> joinNetworks [
	"The container was created on the first network."

	networks associations withIndexDo: [ :each :index |
		index > 1 ifTrue: [ self client connectContainer: self id toNetwork: each key id aliases: each value ] ]
]

{ #category : 'private' }
TCContainer >> keyOfPort: aPort [

	| key |
	key := aPort asString.
	^ (key includes: $/)
		  ifTrue: [ key ]
		  ifFalse: [ key , '/tcp' ]
]

{ #category : 'describing' }
TCContainer >> labelAt: aName put: aValue [
	"The labels that start with org.testcontainers belong to this library: they decide what is removed."

	self refuseReservedLabel: aName.
	labels at: aName put: aValue asString
]

{ #category : 'accessing' }
TCContainer >> lastLinesOfLog: aNumber [

	^ self client logOfContainer: self id tail: aNumber
]

{ #category : 'accessing' }
TCContainer >> log [
	"What the container wrote until now."

	^ self client logOfContainer: self id tail: nil
]

{ #category : 'describing' }
TCContainer >> mount: aFileReference at: aPath [
	"Share a file or a directory of the machine where Docker runs with the container. It has to exist. Prefer #copy:to: when the container only reads: it also works when Docker is on another machine."

	mounts add: {
			('Type' -> 'bind').
			('Source' -> aFileReference asFileReference fullName).
			('Target' -> aPath) } asDictionary
]

{ #category : 'describing' }
TCContainer >> network: aNetwork [

	networks at: aNetwork ifAbsentPut: [ OrderedCollection new ]
]

{ #category : 'describing' }
TCContainer >> network: aNetwork alias: aName [
	"Join a network, on which other containers find this one under aName."

	(networks at: aNetwork ifAbsentPut: [ OrderedCollection new ]) add: aName
]

{ #category : 'private' }
TCContainer >> networkingDescription [
	"A container is created on one network. It joins the others before it starts."

	networks ifEmpty: [ ^ Dictionary new ].
	^ { ('EndpointsConfig'
	   -> { (networks keys first id -> { ('Aliases' -> networks values first asArray) } asDictionary) } asDictionary) } asDictionary
]

{ #category : 'accessing' }
TCContainer >> portFor: aPort [
	"The port of the host that leads to a port of the container."

	^ self portFor: aPort ifAbsent: [
			  TCError signal: (String streamContents: [ :stream |
						   stream << 'The port ' << (self keyOfPort: aPort) << ' of the container of ' << image
						   << ' leads nowhere. Send it #exposePort: before it starts. A container that ended has no port any more.' ]) ]
]

{ #category : 'accessing' }
TCContainer >> portFor: aPort ifAbsent: aBlock [

	^ self ports at: (self keyOfPort: aPort) ifAbsent: aBlock
]

{ #category : 'private' }
TCContainer >> ports [
	"Docker gives a port for IPv4 and one for IPv6, which may differ. The host is an IPv4 address."

	| found |
	ports ifNotNil: [ ^ ports ].
	found := Dictionary new.
	((self details at: 'NetworkSettings') at: 'Ports') keysAndValuesDo: [ :key :bindings |
			(bindings ifNil: [ #(  ) ])
				detect: [ :each | ((each at: 'HostIp') includes: $:) not ]
				ifFound: [ :each | found at: key put: (each at: 'HostPort') asInteger ] ].
	found ifNotEmpty: [ ports := found ].
	^ found
]

{ #category : 'private' }
TCContainer >> portsWith: aBlock [
	"The writer of JSON refuses an object that is there twice, so each port gets a value of its own."

	^ (exposedPorts collect: [ :each | each -> aBlock value ]) asDictionary
]

{ #category : 'printing' }
TCContainer >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: image asString;
		nextPut: $)
]

{ #category : 'private' }
TCContainer >> pullImage [

	(self client hasImage: image) ifTrue: [ ^ self ].
	TCSession report: 'pulls ' , image.
	self client pullImage: image
]

{ #category : 'private' }
TCContainer >> refuseReservedLabel: aName [

	(aName beginsWith: 'org.testcontainers') ifTrue: [
			TCError signal: (String streamContents: [ :stream |
					 stream << 'The label ' << aName << ' is reserved: labels that start with org.testcontainers say what to remove.' ]) ]
]

{ #category : 'operations' }
TCContainer >> run: aCommand [
	"Run a command in the container and wait until it ends. The command is a collection with the program and its arguments, or a string that a shell of the container reads."

	^ self run: aCommand within: 1 day
]

{ #category : 'operations' }
TCContainer >> run: aCommand within: aDuration [
	"As #run:, but signal TCDockerNotAnswering when the command writes nothing for that long."

	^ self client run: (self commandFrom: aCommand) inContainer: self id within: aDuration asMilliSeconds / 1000.0
]

{ #category : 'private' }
TCContainer >> signalNotStarted [

	^ TCContainerNotStarted signal: (String streamContents: [ :stream |
			   stream << 'The container of ' << image << ' is not started, or not any more: send it #start first.' ])
]

{ #category : 'operations' }
TCContainer >> start [
	"Start the container and wait until it is ready. Answer the container. When another process is starting it, wait for that one: there is never a second container."

	starting critical: [ id ifNil: [ TCTestService starting: self by: [ [ self startAndWait ] ifCurtailed: [ self stop ] ] ] ]
]

{ #category : 'private' }
TCContainer >> startAndWait [

	self startIn: TCSession current prepare
]

{ #category : 'private' }
TCContainer >> startIn: aSession [

	isWanted := true.
	session := aSession.
	self
		pullImage;
		create;
		copyFiles;
		joinNetworks.
	self client startContainer: self id.
	self waitUntilReady
]

{ #category : 'operations' }
TCContainer >> stop [
	"Stop the container at once and remove it. Nothing happens when it is not started."

	isWanted := false.
	session ifNil: [ ^ self ].
	session complete: [
			lifeCycle critical: [
					id ifNotNil: [
							self client removeContainer: id.
							session removeContainer: self.
							self forget ].
					networks keysDo: [ :each | each leftBy: self ] ] ]
]

{ #category : 'private' }
TCContainer >> takeLabelsFrom: aRequest [
	"Remove the labels from the request and answer them. Docker does not look at capital and small letters in the name of a field, and reads the long s as an s. So 'labels' and 'LABELS' are also the labels."

	| found longS |
	found := Dictionary new.
	longS := String with: (Character value: 16r17F).
	aRequest keys
		select: [ :each | (each asLowercase copyReplaceAll: longS with: 's') = 'labels' ]
		thenDo: [ :each | found addAll: ((aRequest removeKey: each) ifNil: [ Dictionary new ]) ].
	^ found
]

{ #category : 'accessing' }
TCContainer >> timeLimit [

	^ timeLimit
]

{ #category : 'describing' }
TCContainer >> timeLimit: aDuration [
	"How long each condition may take that has no time limit of its own."

	timeLimit := aDuration
]

{ #category : 'describing' }
TCContainer >> waitFor: aWait [
	"Say when the container is ready. With several conditions, it is ready when all of them are met. With none, it is ready when its exposed TCP ports accept connections."

	aWait prepare: self.
	waits add: aWait
]

{ #category : 'describing' }
TCContainer >> waitForHttp: aPath onPort: aPort [

	self waitFor: (TCWaitForHttp path: aPath port: aPort)
]

{ #category : 'describing' }
TCContainer >> waitForLog: aString [

	self waitFor: (TCWaitForLog line: aString)
]

{ #category : 'private' }
TCContainer >> waitUntilReady [

	self effectiveWaits do: [ :each | each waitUntilReady: self ]
]

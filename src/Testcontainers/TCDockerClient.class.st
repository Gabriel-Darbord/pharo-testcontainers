"
I talk to Docker through its HTTP API. Each request has its own connection, so several processes can use me at the same time.

I know requests and answers, and nothing of the life of a container: that is TCContainer and TCSession.

	TCDockerClient new version at: 'Version'
"
Class {
	#name : 'TCDockerClient',
	#superclass : 'Object',
	#instVars : [
		'host',
		'version',
		'connectionTimeout'
	],
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'instance creation' }
TCDockerClient class >> on: aDockerHost [

	^ self new
		  host: aDockerHost;
		  yourself
]

{ #category : 'private' }
TCDockerClient >> apiVersion [

	version ifNil: [ self version ].
	^ version
]

{ #category : 'operations - networks' }
TCDockerClient >> connectContainer: anId toNetwork: aNetworkId aliases: aliases [

	self
		post: {
				'networks'.
				aNetworkId.
				'connect' }
		query: {  }
		json: {
				('Container' -> anId).
				('EndpointConfig' -> { ('Aliases' -> aliases asArray) } asDictionary) } asDictionary
		within: self requestTimeout
]

{ #category : 'accessing' }
TCDockerClient >> connectionTimeout: seconds [
	"How long Docker may take to accept a connection and to say its version."

	connectionTimeout := seconds
]

{ #category : 'operations - containers' }
TCDockerClient >> containersLabelled: aLabel [
	"The identifiers of the containers with this label, running or not. A label is written name=value."

	^ (self json: (self get: #( 'containers' 'json' ) query: {
				    ('all' -> 'true').
				    ('filters' -> (self filterOfLabel: aLabel)) })) collect: [ :each | each at: 'Id' ]
]

{ #category : 'operations - containers' }
TCDockerClient >> contentsOfFile: aPath inContainer: anId [
	"Docker answers a link as such, and says in a header where it leads in the end."

	| response details target |
	response := self
		            get: {
				            'containers'.
				            anId.
				            'archive' }
		            query: { ('path' -> aPath) }.
	details := STONJSON fromString: (response headers at: 'X-Docker-Container-Path-Stat') base64Decoded utf8Decoded.
	target := details at: 'linkTarget'.
	target ifNotEmpty: [ ^ self contentsOfFile: target inContainer: anId ].
	^ (TCArchive contentsOfFileIn: response contents) ifNil: [
			  TCError signal: (String streamContents: [ :stream |
						   stream << aPath
						   << ' is no file in the container, but for example a directory. Ask for one of the files in it, or read it with #run:.' ]) ]
]

{ #category : 'operations - containers' }
TCDockerClient >> copyArchive: aByteArray toContainer: anId [
	"The paths in the archive start from the root of the container."

	self
		send: ((ZnRequest put: (self
						   urlTo: {
								   'containers'.
								   anId.
								   'archive' }
						   query: { ('path' -> '/') }))
				 entity: (ZnByteArrayEntity with: aByteArray type: 'application/x-tar');
				 yourself)
		within: self requestTimeout
]

{ #category : 'operations - containers' }
TCDockerClient >> createContainer: aDescription [
	"Answer the identifier of the new container."

	^ (self json: (self
			    post: #( 'containers' 'create' )
			    query: {  }
			    json: aDescription
			    within: self requestTimeout)) at: 'Id'
]

{ #category : 'operations - networks' }
TCDockerClient >> createNetwork: aName labels: aDictionary [
	"Answer the identifier of the new network."

	^ (self json: (self
			    post: #( 'networks' 'create' )
			    query: {  }
			    json: {
					    ('Name' -> aName).
					    ('Labels' -> aDictionary) } asDictionary
			    within: self requestTimeout)) at: 'Id'
]

{ #category : 'operations - containers' }
TCDockerClient >> detailsOfContainer: anId [
	"What `docker inspect` shows."

	^ self json: (self
			   get: {
					   'containers'.
					   anId.
					   'json' }
			   query: {  })
]

{ #category : 'private - requests' }
TCDockerClient >> exchange: aRequest within: seconds [

	| stream |
	stream := self host openStreamWithin: connectionTimeout.
	^ [
		  [
			  stream timeout: seconds.
			  aRequest writeOn: stream.
			  stream flush.
			  self readResponseFrom: stream ]
			  on: ConnectionTimedOut
			  do: [ self host signalNotAnsweringAfter: seconds ] ] ensure: [ stream socket destroy ]
]

{ #category : 'private' }
TCDockerClient >> filterOfLabel: aLabel [

	^ STONJSON toString: { ('label' -> { aLabel }) } asDictionary
]

{ #category : 'private - requests' }
TCDockerClient >> get: segments query: associations [

	^ self send: (ZnRequest get: (self urlTo: segments query: associations)) within: self requestTimeout
]

{ #category : 'operations - images' }
TCDockerClient >> hasImage: aName [

	^ [
		  self get: { 'images' } , ($/ split: aName) , { 'json' } query: {  }.
		  true ]
		  on: TCDockerError
		  do: [ :error |
				  error isNotFound
					  ifTrue: [ false ]
					  ifFalse: [ error pass ] ]
]

{ #category : 'accessing' }
TCDockerClient >> host [

	^ host ifNil: [ host := TCDockerHost current ]
]

{ #category : 'accessing' }
TCDockerClient >> host: aDockerHost [

	host := aDockerHost
]

{ #category : 'initialization' }
TCDockerClient >> initialize [

	super initialize.
	connectionTimeout := 10
]

{ #category : 'private - requests' }
TCDockerClient >> json: aResponse [

	^ STONJSON fromString: aResponse contents utf8Decoded
]

{ #category : 'operations - containers' }
TCDockerClient >> logOfContainer: anId tail: aNumber [
	"The last lines of the log, or the whole of it when aNumber is nil."

	| response |
	response := self
		            get: {
				            'containers'.
				            anId.
				            'logs' }
		            query: {
				            ('stdout' -> 'true').
				            ('stderr' -> 'true').
				            ('tail' -> (aNumber ifNil: [ 'all' ]) asString) }.
	^ (response contentType sub endsWith: 'raw-stream')
		  ifTrue: [ TCOutput plain: response contents ]
		  ifFalse: [ TCOutput multiplexed: response contents ]
]

{ #category : 'private' }
TCDockerClient >> minorOf: aVersion [

	^ (aVersion copyAfter: $.) asInteger ifNil: [ TCError signal: aVersion printString , ' is no version of the API of Docker' ]
]

{ #category : 'operations - networks' }
TCDockerClient >> networksLabelled: aLabel [

	^ (self json: (self get: #( 'networks' ) query: { ('filters' -> (self filterOfLabel: aLabel)) })) collect: [ :each |
		  each at: 'Id' ]
]

{ #category : 'private - requests' }
TCDockerClient >> post: segments query: associations json: anObject within: seconds [

	| request |
	request := ZnRequest post: (self urlTo: segments query: associations).
	request entity: (anObject
			 ifNil: [ ZnByteArrayEntity with: #[  ] type: ZnMimeType applicationOctetStream ]
			 ifNotNil: [ ZnEntity json: (STONJSON toString: anObject) ]).
	^ self send: request within: seconds
]

{ #category : 'operations - images' }
TCDockerClient >> pullImage: aName [
	"Docker answers while it pulls. An error in the middle of it is one of the lines of the answer, under the status of a success."

	| answer |
	answer := [
		          self
			          post: #( 'images' 'create' )
			          query: { ('fromImage' -> aName) }
			          json: nil
			          within: self pullTimeout ]
		          on: TCDockerError
		          do: [ :error | self signalNoImage: aName reason: error messageText ].
	answer contents utf8Decoded linesDo: [ :line |
		line ifNotEmpty: [ (STONJSON fromString: line) at: 'error' ifPresent: [ :reason | self signalNoImage: aName reason: reason ] ] ]
]

{ #category : 'private' }
TCDockerClient >> pullTimeout [
	"How many seconds Docker may be silent while it pulls an image. It is silent while it unpacks a large layer."

	^ 600
]

{ #category : 'private - requests' }
TCDockerClient >> readResponseFrom: aStream [
	"Read bytes, whatever their type, up to the end Docker announces or up to the end of the connection. The usual way to read a response refuses large contents."

	| response entity bytes |
	response := ZnResponse readHeaderFrom: aStream.
	entity := response code = 204 ifFalse: [
			          ZnEntityReader new
				          headers: response headers;
				          stream: aStream;
				          streaming;
				          allowReadingUpToEnd;
				          readEntity ].
	bytes := entity ifNil: [ #[  ] ] ifNotNil: [ entity stream upToEnd ].
	^ response
		  entity: (ZnByteArrayEntity with: bytes type: (response contentType ifNil: [ ZnMimeType applicationOctetStream ]));
		  yourself
]

{ #category : 'private - requests' }
TCDockerClient >> remove: segments query: associations [
	"What is already removed, or being removed, is as it should be."

	[ self send: (ZnRequest delete: (self urlTo: segments query: associations)) within: self requestTimeout ]
		on: TCDockerError
		do: [ :error | (error isNotFound or: [ error isConflict ]) ifFalse: [ error pass ] ]
]

{ #category : 'operations - containers' }
TCDockerClient >> removeContainer: anId [
	"Stop the container at once and remove it, with the volumes that have no name. It is no error when it is already gone, or on its way."

	self
		remove: {
				'containers'.
				anId }
		query: {
				('force' -> 'true').
				('v' -> 'true') }
]

{ #category : 'operations - networks' }
TCDockerClient >> removeNetwork: anId [

	self
		remove: {
				'networks'.
				anId }
		query: {  }
]

{ #category : 'private - requests' }
TCDockerClient >> requestTimeout [
	"How many seconds Docker may take to answer an ordinary request. A busy machine takes long to create or start a container."

	^ 60
]

{ #category : 'operations - containers' }
TCDockerClient >> run: aCommand inContainer: anId within: seconds [
	"Wait until the command ends. Its output comes in blocks, whatever the type Docker gives to its answer."

	| execution output |
	execution := (self json: (self
			               post: {
					               'containers'.
					               anId.
					               'exec' }
			               query: {  }
			               json: {
					               ('Cmd' -> aCommand).
					               ('AttachStdout' -> true).
					               ('AttachStderr' -> true) } asDictionary
			               within: self requestTimeout)) at: 'Id'.
	output := TCOutput multiplexed: (self
			           post: {
					           'exec'.
					           execution.
					           'start' }
			           query: {  }
			           json: {
					           ('Detach' -> false).
					           ('Tty' -> false) } asDictionary
			           within: seconds) contents.
	^ TCCommandResult new
		  command: aCommand;
		  log: output;
		  exitCode: ((self json: (self
						     get: {
								     'exec'.
								     execution.
								     'json' }
						     query: {  })) at: 'ExitCode');
		  yourself
]

{ #category : 'private - requests' }
TCDockerClient >> send: aRequest within: seconds [
	"Answer the response of Docker, with its whole content in memory."

	| response |
	aRequest setConnectionClose.
	response := [ self exchange: aRequest within: seconds ]
		            on: ConnectionClosed , ZnParseError , ZnIncomplete
		            do: [ self host signalNotSpeakingHttp ].
	response code >= 400 ifTrue: [ self signalErrorOf: response ].
	^ response
]

{ #category : 'private - requests' }
TCDockerClient >> signalErrorOf: aResponse [

	| text message |
	text := aResponse contents utf8Decoded.
	message := [ (STONJSON fromString: text) at: 'message' ]
		           on: Error
		           do: [ text ].
	TCDockerError signalStatus: aResponse code message: message
]

{ #category : 'private' }
TCDockerClient >> signalNoImage: aName reason: aReason [

	^ TCImageNotFound signal: (String streamContents: [ :stream |
				   stream << 'Docker does not have the image ' << aName << ' and could not pull it: ' << aReason
				   << '. Check the name and the tag. If the image is in a registry that asks for a login, run `docker pull ' << aName
				   << '` first: this library uses the images Docker already has.' ])
]

{ #category : 'operations - containers' }
TCDockerClient >> startContainer: anId [

	self
		post: {
				'containers'.
				anId.
				'start' }
		query: {  }
		json: nil
		within: self requestTimeout
]

{ #category : 'private - requests' }
TCDockerClient >> urlTo: segments query: associations [

	| url |
	url := ZnUrl new
		       scheme: #http;
		       host: 'docker';
		       addPathSegment: 'v' , self apiVersion;
		       addPathSegments: segments;
		       yourself.
	associations do: [ :each | url queryAt: each key put: each value ].
	^ url
]

{ #category : 'operations - docker' }
TCDockerClient >> version [
	"What Docker says about itself. This is also how to learn whether there is a Docker: when anything goes wrong with the answer, what listens there is something else."

	^ [
		  | answer |
		  answer := self json: (self send: (ZnRequest get: 'http://docker/version') within: connectionTimeout).
		  version := self versionFor: answer.
		  answer ]
		  on: Error - TCDockerUnavailable
		  do: [ :error | self host signalNotDockerBecause: error description ]
]

{ #category : 'private' }
TCDockerClient >> versionFor: anAnswer [
	"I was written for version 1.44 of the API. A Docker that does not know it yet, or no longer, gets the nearest one it knows. The first ones do not say the oldest version they know."

	| newest oldest |
	newest := anAnswer at: 'ApiVersion'.
	oldest := anAnswer at: 'MinAPIVersion' ifAbsent: [ newest ].
	^ '1.' , ((44 min: (self minorOf: newest)) max: (self minorOf: oldest)) asString
]

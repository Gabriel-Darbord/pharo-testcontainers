"
I wait until a container answers an HTTP request. A status from 200 to 299 is the answer waited for, unless one says otherwise.

	container waitFor: (TCWaitForHttp path: '/health' port: 8080).
	container waitFor: ((TCWaitForHttp path: '/' port: 8080) status: 401).
	container waitFor: ((TCWaitForHttp path: '/' port: 8080)
		condition: [ :response | response contents includesSubstring: 'green' ])
"
Class {
	#name : 'TCWaitForHttp',
	#superclass : 'TCWait',
	#instVars : [
		'port',
		'path',
		'condition',
		'needsBody',
		'patience'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

{ #category : 'instance creation' }
TCWaitForHttp class >> path: aPath port: aPort [

	^ self new
		  path: aPath port: aPort;
		  yourself
]

{ #category : 'private' }
TCWaitForHttp >> bytesOf: aResponse from: aStream [
	"Zinc has begun to decompress a body when it has read the header. That ends in an error of any kind when the body is cut."

	^ (aResponse headers at: 'Content-Encoding' ifAbsent: [ '' ]) = 'gzip'
		  ifTrue: [ aResponse entity stream upToEnd asByteArray ]
		  ifFalse: [ (TCHttpBody of: aResponse on: aStream) bytes ]
]

{ #category : 'accessing' }
TCWaitForHttp >> condition: aBlock [
	"aBlock receives the ZnResponse, with its whole body, and answers whether it is the one waited for."

	condition := aBlock.
	needsBody := true
]

{ #category : 'accessing' }
TCWaitForHttp >> description [

	^ String streamContents: [ :stream | stream << 'the right HTTP answer to GET ' << path << ' on its port ' << port asString ]
]

{ #category : 'private' }
TCWaitForHttp >> getFrom: aHost port: aPort within: seconds [
	"A redirection is an answer as any other. The seconds are for the connection and for each time the service is silent, not for the whole answer."

	| client |
	client := ZnClient new.
	^ [
		  client
			  streaming: true;
			  followRedirects: false;
			  numberOfRetries: 0;
			  timeout: seconds;
			  host: aHost;
			  port: aPort;
			  path: path;
			  get.
		  needsBody ifTrue: [ self readBodyOf: client response from: client connection ].
		  client response ] ensure: [ client close ]
]

{ #category : 'initialization' }
TCWaitForHttp >> initialize [

	super initialize.
	self statusCondition: [ :status | status between: 200 and: 299 ]
]

{ #category : 'testing' }
TCWaitForHttp >> isMetBy: aContainer within: seconds [
	"Whatever goes wrong while the answer is read, there was no whole one. The service may give it the next time. An error of the condition goes to the user."

	| hostPort response |
	hostPort := aContainer portFor: port ifAbsent: [ ^ false ].
	response := [
		            [ self getFrom: aContainer host port: hostPort within: (seconds min: patience) ]
			            on: ConnectionTimedOut
			            do: [ ^ self wasSilent ] ]
		            on: Error
		            do: [ :error | ^ self notYet: 'there was no whole HTTP answer, but ' , error class name ].
	^ (condition value: response) or: [ self notYet: 'the answer had the status ' , response code asString ]
]

{ #category : 'initialization' }
TCWaitForHttp >> path: aPath port: aPort [

	path := aPath.
	port := aPort
]

{ #category : 'initialization' }
TCWaitForHttp >> prepare: aContainer [

	aContainer exposePort: port
]

{ #category : 'private' }
TCWaitForHttp >> readBodyOf: aResponse from: aStream [
	"Zinc refuses a large body, and a text with a byte that does not fit its encoding. Neither says anything about the service, so both are read here."

	| type bytes |
	type := aResponse contentType ifNil: [ ZnMimeType textPlain ].
	bytes := aResponse entity ifNil: [ #[  ] ] ifNotNil: [ self bytesOf: aResponse from: aStream ].
	aResponse entity: (type isBinary
			 ifTrue: [ ZnByteArrayEntity with: bytes type: type ]
			 ifFalse: [
					 (ZnStringEntity type: type)
						 string: (self textOf: bytes encodedIn: type charSet);
						 yourself ])
]

{ #category : 'accessing' }
TCWaitForHttp >> status: anInteger [

	self statusCondition: [ :status | status = anInteger ]
]

{ #category : 'private' }
TCWaitForHttp >> statusCondition: aBlock [
	"aBlock receives the status alone. So the body is not read, whatever its size and its kind."

	condition := [ :response | aBlock value: response code ].
	needsBody := false
]

{ #category : 'private' }
TCWaitForHttp >> textOf: bytes encodedIn: aName [
	"In Latin-1, each byte is a character. So it reads what no other encoding does, and what names an encoding that Pharo does not know."

	^ [ bytes decodeWith: (aName ifNil: [ 'utf-8' ]) ]
		  on: Error
		  do: [ bytes decodeWith: 'iso-8859-1' ]
]

{ #category : 'operations' }
TCWaitForHttp >> waitUntilReady: aContainer [
	"A request can get lost while the service starts. So the first one waits a few seconds only, and each one that got no answer gives the next one more time."

	patience := 5.
	^ super waitUntilReady: aContainer
]

{ #category : 'private' }
TCWaitForHttp >> wasSilent [

	self notYet: (String streamContents: [ :stream | stream << 'the service was silent for ' << patience asString << ' seconds' ]).
	patience := patience * 2.
	^ false
]

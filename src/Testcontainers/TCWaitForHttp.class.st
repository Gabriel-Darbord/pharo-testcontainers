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
		'needsBody'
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

	| bytes |
	bytes := (TCHttpBody of: aResponse on: aStream) bytes.
	^ (bytes isNotEmpty and: [ (aResponse headers at: 'Content-Encoding' ifAbsent: [ '' ]) = 'gzip' ])
		  ifTrue: [ (GZipReadStream on: bytes) upToEnd asByteArray ]
		  ifFalse: [ bytes ]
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
	"A redirection is an answer as any other. Only the header is read by Zinc, which would begin to read a body even where there is none."

	| client |
	client := ZnClient new.
	^ [
		  client
			  reader: [ :stream | ZnResponse readHeaderFrom: stream ];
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
	"A service that starts can lose a request, so another one is sent when no answer comes. An error of the condition goes to the user."

	| hostPort |
	hostPort := aContainer portFor: port ifAbsent: [ ^ false ].
	^ TCRepeatedRequest new
		  request: [ self tryToGetFrom: aContainer host port: hostPort within: seconds ];
		  onSilence: [ :passed | self noAnswerAfter: passed ];
		  isAnsweredWithin: seconds
		  by: [ :response | (condition value: response) or: [ self notYet: 'the answer had the status ' , response code asString ] ]
]

{ #category : 'private' }
TCWaitForHttp >> noAnswerAfter: seconds [

	self notYet:
		(String streamContents: [ :stream | stream << 'there was no whole HTTP answer after ' << seconds asString << ' seconds' ])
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
	bytes := self bytesOf: aResponse from: aStream.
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

{ #category : 'private' }
TCWaitForHttp >> tryToGetFrom: aHost port: aPort within: seconds [
	"Whatever goes wrong while the answer is read, there was no whole one. The service may give it the next time."

	^ [ self getFrom: aHost port: aPort within: seconds ]
		  on: Error
		  do: [ :error |
				  self notYet: 'there was no whole HTTP answer, but ' , error class name.
				  nil ]
]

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
		'condition'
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

{ #category : 'accessing' }
TCWaitForHttp >> condition: aBlock [
	"aBlock receives the ZnResponse and answers whether it is the one waited for."

	condition := aBlock
]

{ #category : 'accessing' }
TCWaitForHttp >> description [

	^ String streamContents: [ :stream | stream << 'the right HTTP answer to GET ' << path << ' on its port ' << port asString ]
]

{ #category : 'private' }
TCWaitForHttp >> getFrom: aHost port: aPort within: seconds [
	"A redirection is an answer as any other."

	| client |
	client := ZnClient new.
	^ [
		  client
			  beOneShot;
			  followRedirects: false;
			  numberOfRetries: 0;
			  timeout: seconds;
			  host: aHost;
			  port: aPort;
			  path: path;
			  get;
			  response ] ensure: [ client close ]
]

{ #category : 'initialization' }
TCWaitForHttp >> initialize [

	super initialize.
	self condition: [ :response | response isSuccess ]
]

{ #category : 'testing' }
TCWaitForHttp >> isMetBy: aContainer within: seconds [

	| hostPort response |
	hostPort := aContainer portFor: port ifAbsent: [ ^ false ].
	response := [ self getFrom: aContainer host port: hostPort within: seconds ]
		            on: NetworkError , ZnParseError , ZnIncomplete
		            do: [ :error | ^ self notYet: 'there was no HTTP answer, but ' , error class name ].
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

{ #category : 'accessing' }
TCWaitForHttp >> status: anInteger [

	self condition: [ :response | response code = anInteger ]
]

"
I run the table of scenarios of the directory checks with this library and write what was seen. The script python_side.py does the same with testcontainers-python, and compare.py compares both.

	TCComparison run: 'checks/scenarios.json' writeTo: 'pharo.json'
"
Class {
	#name : 'TCComparison',
	#superclass : 'Object',
	#instVars : [
		'images',
		'network',
		'containers'
	],
	#category : 'Testcontainers-Checks',
	#package : 'Testcontainers-Checks'
}

{ #category : 'running' }
TCComparison class >> run: aTableFile writeTo: aFile [

	| table seen |
	table := STONJSON fromString: aTableFile asFileReference contents.
	seen := (table at: 'scenarios') collect: [ :each |
			        self new
				        images: (table at: 'images');
				        play: each ].
	aFile asFileReference
		ensureDelete;
		writeStreamDo: [ :stream | STONJSON put: seen onStreamPretty: stream ]
]

{ #category : 'private' }
TCComparison >> addHealthCheck: aDescription to: aContainer [
	"Docker counts in nanoseconds."

	aContainer customize: [ :request |
			request at: 'Healthcheck' put: {
					('Test' -> {
						 'CMD-SHELL'.
						 (aDescription at: 'command') }).
					('Interval' -> ((aDescription at: 'interval') * 1000000)) } asDictionary ]
]

{ #category : 'private' }
TCComparison >> containerFrom: aDescription [

	| container |
	container := TCContainer image: (images at: (aDescription at: 'image')).
	aDescription at: 'command' ifPresent: [ :command | container command: command ].
	aDescription at: 'limit' ifPresent: [ :limit | container timeLimit: limit seconds ].
	(aDescription at: 'environment' ifAbsent: [ Dictionary new ]) keysAndValuesDo: [ :name :value |
		container environmentAt: name put: value ].
	(aDescription at: 'labels' ifAbsent: [ Dictionary new ]) keysAndValuesDo: [ :name :value | container labelAt: name put: value ].
	(aDescription at: 'ports' ifAbsent: [ #(  ) ]) do: [ :each | container exposePort: each ].
	(aDescription at: 'files' ifAbsent: [ #(  ) ]) do: [ :each |
			container
				copy: (each at: 'bytes' ifPresent: [ :bytes | bytes asByteArray ] ifAbsent: [ each at: 'text' ])
				to: (each at: 'path')
				mode: (each at: 'mode' ifAbsent: [ 8r644 ]) ].
	(aDescription at: 'network' ifAbsent: [ false ]) ifTrue: [ container network: network alias: (aDescription at: 'alias') ].
	aDescription at: 'health' ifPresent: [ :health | self addHealthCheck: health to: container ].
	(aDescription at: 'wait' ifAbsent: [ #(  ) ]) do: [ :each | container waitFor: (self waitFrom: each) ].
	^ container
]

{ #category : 'private' }
TCComparison >> describe: anError after: milliseconds limit: seconds [

	^ {
		  ('kind' -> (self kindOf: anError)).
		  ('showsLog' -> (#( 'it goes wrong' 'not yet' ) anySatisfy: [ :each | anError messageText includesSubstring: each ])).
		  ('beforeTheLimit' -> (milliseconds < (seconds * 800))) } asOrderedDictionary
]

{ #category : 'private' }
TCComparison >> get: aPath from: anAddress [

	| client |
	client := ZnClient new
		          url: ('http://{1}{2}' format: {
						           anAddress.
						           aPath });
		          get;
		          yourself.
	^ {
		  ('status' -> client response code).
		  ('body' -> client contents) } asOrderedDictionary
]

{ #category : 'initialization' }
TCComparison >> images: aDictionary [

	images := aDictionary
]

{ #category : 'private' }
TCComparison >> kindOf: anError [
	"The words of the table for the errors, which each library names in its own way."

	^ {
		  (TCImageNotFound -> 'missing image').
		  (TCWaitTimedOut -> 'out of time').
		  (TCContainerStopped -> 'stopped early').
		  (TCDockerError -> 'refused by Docker') }
		  detect: [ :each | each key handles: anError ]
		  ifFound: [ :each | each value ]
		  ifNone: [ 'other: ' , anError description ]
]

{ #category : 'private' }
TCComparison >> look: aStep [

	| container |
	container := containers at: (aStep at: 'container') + 1.
	aStep at: 'run' ifPresent: [ :command |
			| result |
			result := container run: command.
			^ {
				  ('exitCode' -> result exitCode).
				  ('output' -> ((aStep at: 'ignoreOutput' ifAbsent: [ false ]) ifFalse: [ result log contents ])) } asOrderedDictionary ].
	aStep at: 'http' ifPresent: [ :path | ^ self get: path from: (container addressFor: (aStep at: 'port')) ].
	aStep at: 'portOnHost' ifPresent: [ :port |
			| chosen |
			chosen := container portFor: port.
			^ { ('isChosenByDocker' -> (chosen >= 1024 and: [ chosen ~= port ])) } asDictionary ].
	aStep at: 'file' ifPresent: [ :path | ^ { ('bytes' -> (container contentsOfFile: path) base64Encoded) } asDictionary ].
	^ {
		  ('output' -> container log output).
		  ('errors' -> container log errorOutput) } asOrderedDictionary
]

{ #category : 'running' }
TCComparison >> play: aScenario [
	"The writer of JSON refuses an object that is there twice, so each empty list is a new one."

	| seen clock |
	seen := {
		        ('name' -> (aScenario at: 'name')).
		        ('error' -> nil).
		        ('results' -> Array new).
		        ('inspect' -> Array new) } asOrderedDictionary.
	network := TCNetwork new.
	containers := OrderedCollection new.
	clock := Time millisecondClockValue.
	[
		[
			(aScenario at: 'containers') do: [ :each | containers add: (self containerFrom: each) start ].
			seen at: 'results' put: ((aScenario at: 'then') collect: [ :each | self look: each ]).
			seen at: 'inspect' put: (containers collect: [ :each | each details ] as: Array) ]
			on: TCError
			do: [ :error |
					seen at: 'error' put: (self
							 describe: error
							 after: (Time millisecondsSince: clock)
							 limit: ((aScenario at: 'containers') last at: 'limit' ifAbsent: [ 60 ])) ] ] ensure: [
		containers do: [ :each | each stop ] ].
	^ seen
]

{ #category : 'private' }
TCComparison >> waitFrom: aDescription [

	aDescription at: 'http' ifPresent: [ :path |
			^ (TCWaitForHttp path: path port: (aDescription at: 'port'))
				  status: (aDescription at: 'status' ifAbsent: [ 200 ]);
				  yourself ].
	aDescription at: 'port' ifPresent: [ :port | ^ TCWaitForPort on: port ].
	aDescription at: 'log' ifPresent: [ :text |
			^ (TCWaitForLog line: text)
				  times: (aDescription at: 'times' ifAbsent: [ 1 ]);
				  yourself ].
	aDescription at: 'regex' ifPresent: [ :pattern | ^ TCWaitForLog regex: pattern ].
	aDescription at: 'command' ifPresent: [ :command | ^ TCWaitForCommand command: command ].
	^ TCWaitForHealthCheck new
]

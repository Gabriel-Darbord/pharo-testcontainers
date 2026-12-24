"
I find where Docker listens, in the order the docker command looks: the environment variable DOCKER_HOST, the context DOCKER_CONTEXT names, the current context of the configuration file, and the default socket.

	TCDockerHostFinder new find
"
Class {
	#name : 'TCDockerHostFinder',
	#superclass : 'Object',
	#instVars : [
		'environment',
		'configurationDirectory'
	],
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'private' }
TCDockerHostFinder >> configuration [

	| file |
	file := self configurationDirectory / 'config.json'.
	^ file exists
		  ifTrue: [ self readJson: file ]
		  ifFalse: [ Dictionary new ]
]

{ #category : 'accessing' }
TCDockerHostFinder >> configurationDirectory [

	^ configurationDirectory ifNil: [
		  (self variable: 'DOCKER_CONFIG') ifNil: [ FileLocator home / '.docker' ] ifNotNil: [ :path | path asFileReference ] ]
]

{ #category : 'accessing' }
TCDockerHostFinder >> configurationDirectory: aFileReference [

	configurationDirectory := aFileReference
]

{ #category : 'private' }
TCDockerHostFinder >> contextFiles [

	| directory |
	directory := self configurationDirectory / 'contexts' / 'meta'.
	directory exists ifFalse: [ ^ #(  ) ].
	^ directory directories collect: [ :each | each / 'meta.json' ] thenSelect: [ :each | each exists ]
]

{ #category : 'private' }
TCDockerHostFinder >> contextName [
	"A context without a name, or whose name is no text, is the default one for the docker command."

	| name |
	(self variable: 'DOCKER_CONTEXT') ifNotNil: [ :variable | ^ variable ].
	name := self configuration at: 'currentContext' ifAbsent: [ '' ].
	^ (name isString and: [ name isNotEmpty ])
		  ifTrue: [ name ]
		  ifFalse: [ 'default' ]
]

{ #category : 'accessing' }
TCDockerHostFinder >> defaultUrl [

	^ 'unix:///var/run/docker.sock'
]

{ #category : 'accessing' }
TCDockerHostFinder >> environment [

	^ environment ifNil: [ OSEnvironment current ]
]

{ #category : 'accessing' }
TCDockerHostFinder >> environment: aDictionary [

	environment := aDictionary
]

{ #category : 'finding' }
TCDockerHostFinder >> find [

	^ (self variable: 'DOCKER_HOST') ifNil: [ self hostOfContext: self contextName ] ifNotNil: [ :url |
			  self refuseTlsAt: url.
			  TCDockerHost url: url origin: 'the environment variable DOCKER_HOST' ]
]

{ #category : 'private' }
TCDockerHostFinder >> hostOfContext: aName [
	"Docker keeps each context in a directory named after a hash. The name is also in the file, so no hash is needed to find it."

	aName = 'default' ifTrue: [ ^ TCDockerHost url: self defaultUrl origin: 'the default of Docker' ].
	^ (self contextFiles collect: [ :each | self readJson: each ])
		  detect: [ :each | (each at: 'Name' ifAbsent: [ nil ]) = aName ]
		  ifFound: [ :context | self hostOfContext: aName in: context ]
		  ifNone: [ self signalNoContext: aName ]
]

{ #category : 'private' }
TCDockerHostFinder >> hostOfContext: aName in: aDictionary [
	"Like the docker command: a context whose endpoint names no host stands for the default socket, and one without an endpoint for Docker is an error."

	| endpoints endpoint url |
	endpoints := aDictionary at: 'Endpoints' ifAbsent: [ nil ].
	endpoint := endpoints isDictionary ifTrue: [ endpoints at: 'docker' ifAbsent: [ nil ] ].
	endpoint isDictionary ifFalse: [ ^ self signalNoEndpointInContext: aName ].
	url := (endpoint at: 'Host' ifAbsent: [ nil ]) ifNil: [ '' ].
	url isString ifFalse: [ ^ self signalNoEndpointInContext: aName ].
	^ TCDockerHost url: (url ifEmpty: [ self defaultUrl ]) origin: 'the Docker context ' , aName
]

{ #category : 'private' }
TCDockerHostFinder >> readJson: aFileReference [
	"A dictionary. The docker command goes on as if a file it cannot read was empty, and warns."

	| contents read |
	contents := aFileReference contents trimBoth.
	contents ifEmpty: [ ^ Dictionary new ].
	read := [ STONJSON fromString: contents ]
		        on: STONReaderError
		        do: [ #invalid ].
	read ifNil: [ ^ Dictionary new ].
	read isDictionary ifTrue: [ ^ read ].
	TCSession report: ('ignores {1}, which does not hold a JSON object' format: { aFileReference fullName }).
	^ Dictionary new
]

{ #category : 'private' }
TCDockerHostFinder >> refuseTlsAt: aUrl [

	(self variable: 'DOCKER_TLS_VERIFY') ifNil: [ ^ self ].
	(aUrl beginsWith: 'unix:') ifTrue: [ ^ self ].
	TCDockerNotFound signal:
		'DOCKER_TLS_VERIFY is set, and this library does not talk to Docker with TLS. Reach the socket of Docker through a tunnel, as with `ssh -L`, and set DOCKER_HOST to the local end.'
]

{ #category : 'private' }
TCDockerHostFinder >> signalNoContext: aName [

	^ TCDockerNotFound signal: (String streamContents: [ :stream |
				   stream << 'The current Docker context is ' << aName
				   <<
				   ', and there is no context with this name. `docker context ls` lists the contexts, and `docker context use` chooses one.' ])
]

{ #category : 'private' }
TCDockerHostFinder >> signalNoEndpointInContext: aName [

	^ TCDockerNotFound signal: (String streamContents: [ :stream |
				   stream << 'The Docker context ' << aName
				   << ' does not say where Docker listens. `docker context inspect` shows it, and `docker context use` chooses another one.' ])
]

{ #category : 'private' }
TCDockerHostFinder >> variable: aName [
	"A variable that is set to nothing counts as not set."

	^ self environment at: aName ifPresent: [ :value | value ifEmpty: [ nil ] ] ifAbsent: [ nil ]
]

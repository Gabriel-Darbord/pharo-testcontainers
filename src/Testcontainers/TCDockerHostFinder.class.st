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

	^ (self variable: 'DOCKER_CONTEXT') ifNil: [ self configuration at: 'currentContext' ifAbsent: [ 'default' ] ]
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

	| contexts |
	aName = 'default' ifTrue: [ ^ TCDockerHost url: 'unix:///var/run/docker.sock' origin: 'the default of Docker' ].
	contexts := self contextFiles collect: [ :each | self readJson: each ].
	^ contexts
		  detect: [ :each | (each at: 'Name') = aName ]
		  ifFound: [ :context |
		  TCDockerHost url: (((context at: 'Endpoints') at: 'docker') at: 'Host') origin: 'the Docker context ' , aName ]
		  ifNone: [ self signalNoContext: aName ]
]

{ #category : 'private' }
TCDockerHostFinder >> readJson: aFileReference [

	^ aFileReference readStreamDo: [ :stream | STONJSON fromStream: stream ]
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
TCDockerHostFinder >> variable: aName [
	"A variable that is set to nothing counts as not set."

	^ self environment at: aName ifPresent: [ :value | value ifEmpty: [ nil ] ] ifAbsent: [ nil ]
]

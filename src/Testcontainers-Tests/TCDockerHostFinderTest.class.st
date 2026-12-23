"
I test TCDockerHostFinder with a configuration directory in memory.
"
Class {
	#name : 'TCDockerHostFinderTest',
	#superclass : 'TestCase',
	#instVars : [
		'finder',
		'directory'
	],
	#category : 'Testcontainers-Tests-Docker',
	#package : 'Testcontainers-Tests',
	#tag : 'Docker'
}

{ #category : 'helpers' }
TCDockerHostFinderTest >> configuration: aString [

	directory / 'config.json' writeStreamDo: [ :stream | stream nextPutAll: aString ]
]

{ #category : 'helpers' }
TCDockerHostFinderTest >> context: aName at: aUrl [

	| meta |
	meta := (directory / 'contexts' / 'meta' / aName hash asString) ensureCreateDirectory / 'meta.json'.
	meta writeStreamDo: [ :stream |
			stream nextPutAll: (STONJSON toString: {
						 ('Name' -> aName).
						 ('Endpoints' -> { ('docker' -> { ('Host' -> aUrl) } asDictionary) } asDictionary) } asDictionary) ]
]

{ #category : 'helpers' }
TCDockerHostFinderTest >> currentContext: aName [

	directory / 'config.json' writeStreamDo: [ :stream |
		stream nextPutAll: (STONJSON toString: { ('currentContext' -> aName) } asDictionary) ]
]

{ #category : 'running' }
TCDockerHostFinderTest >> setUp [

	super setUp.
	directory := FileSystem memory root / '.docker'.
	directory ensureCreateDirectory.
	finder := TCDockerHostFinder new
		          environment: Dictionary new;
		          configurationDirectory: directory;
		          yourself
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testAddressThatCannotBeUsed [

	finder environment at: 'DOCKER_HOST' put: 'ssh://me@example.org'.
	self should: [ finder find ] raise: TCDockerNotFound withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'ssh://me@example.org').
			self assert: (error messageText includesSubstring: 'tcp://') ]
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testConfigurationWithoutAContext [
	"The docker command uses its default context for each of these, and warns about the last ones."

	#( '' ' ' 'null' '{}' '{"currentContext":""}' '{"currentContext":null}' '{' '[]' 'hello' '{"currentContext":3}' ) do: [ :each |
			self configuration: each.
			self assert: finder find url equals: 'unix:///var/run/docker.sock' ]
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testContextOfTheConfiguration [

	self context: 'other' at: 'unix:///other.sock'.
	self context: 'mine' at: 'unix:///mine.sock'.
	self currentContext: 'mine'.
	self assert: finder find url equals: 'unix:///mine.sock'.
	self assert: (finder find origin includesSubstring: 'mine')
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testContextOfTheEnvironmentWinsOverTheConfiguration [

	self context: 'other' at: 'tcp://127.0.0.1:2375'.
	self currentContext: 'mine'.
	finder environment at: 'DOCKER_CONTEXT' put: 'other'.
	self assert: finder find url equals: 'tcp://127.0.0.1:2375'
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testContextThatCannotBeReadDoesNotHideTheOthers [

	self context: 'mine' at: 'unix:///mine.sock'.
	(directory / 'contexts' / 'meta' / 'broken') ensureCreateDirectory / 'meta.json' writeStreamDo: [ :stream |
		stream nextPutAll: '{' ].
	self currentContext: 'mine'.
	self assert: finder find url equals: 'unix:///mine.sock'
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testContextThatDoesNotExist [

	self currentContext: 'gone'.
	self
		should: [ finder find ]
		raise: TCDockerNotFound
		withExceptionDo: [ :error | self assert: (error messageText includesSubstring: 'gone') ]
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testDefaultSocket [

	self assert: finder find url equals: 'unix:///var/run/docker.sock'
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testDirectoryOfTheEnvironment [

	finder := TCDockerHostFinder new
		          environment: { ('DOCKER_CONFIG' -> '/some/place') } asDictionary;
		          yourself.
	self assert: finder configurationDirectory equals: '/some/place' asFileReference
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testDockerHostWinsOverContexts [

	self context: 'mine' at: 'unix:///mine.sock'.
	self currentContext: 'mine'.
	finder environment at: 'DOCKER_HOST' put: 'tcp://docker.example:2375'.
	self assert: finder find url equals: 'tcp://docker.example:2375'.
	self assert: finder find containerHost equals: 'docker.example'.
	self assert: (finder find origin includesSubstring: 'DOCKER_HOST')
]

{ #category : 'tests' }
TCDockerHostFinderTest >> testTlsIsRefused [

	finder environment
		at: 'DOCKER_HOST' put: 'tcp://docker.example:2376';
		at: 'DOCKER_TLS_VERIFY' put: '1'.
	self
		should: [ finder find ]
		raise: TCDockerNotFound
		withExceptionDo: [ :error | self assert: (error messageText includesSubstring: 'TLS') ]
]

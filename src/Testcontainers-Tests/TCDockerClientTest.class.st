"
I test what TCDockerClient does when Docker is not there, does not answer or refuses. My listener is a TCP port on which something else than Docker listens.

What it does with containers is tested through TCContainer.
"
Class {
	#name : 'TCDockerClientTest',
	#superclass : 'TestCase',
	#instVars : [
		'listener'
	],
	#category : 'Testcontainers-Tests-Docker',
	#package : 'Testcontainers-Tests',
	#tag : 'Docker'
}

{ #category : 'helpers' }
TCDockerClientTest >> clientAt: aUrl [

	^ (TCDockerClient on: (TCDockerHost url: aUrl origin: 'a test'))
		  connectionTimeout: 1;
		  yourself
]

{ #category : 'helpers' }
TCDockerClientTest >> clientOfListener [

	listener := Socket newTCP.
	listener listenOn: 0 backlogSize: 5.
	^ self clientAt: 'tcp://127.0.0.1:' , listener localPort asString
]

{ #category : 'running' }
TCDockerClientTest >> tearDown [

	listener ifNotNil: [ listener destroy ].
	super tearDown
]

{ #category : 'tests' }
TCDockerClientTest >> testImageThatDoesNotExist [

	| client |
	client := TCDockerClient new.
	self deny: (client hasImage: 'pharo-testcontainers/no-such-image:1.0').
	self
		should: [ client pullImage: 'pharo-testcontainers/no-such-image:1.0' ]
		raise: TCImageNotFound
		withExceptionDo: [ :error |
		self assert: (error messageText includesSubstring: 'docker pull pharo-testcontainers/no-such-image:1.0') ]
]

{ #category : 'tests' }
TCDockerClientTest >> testNoDockerAtAPath [

	self should: [ (self clientAt: 'unix:///no/such/docker.sock') version ] raise: TCDockerNotFound withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'unix:///no/such/docker.sock').
			self assert: (error messageText includesSubstring: 'Start Docker') ]
]

{ #category : 'tests' }
TCDockerClientTest >> testNoDockerAtAPort [

	| client |
	client := self clientOfListener.
	listener destroy.
	self should: [ client version ] raise: TCDockerNotFound
]

{ #category : 'tests' }
TCDockerClientTest >> testPathOfAFileThatIsNoSocket [

	| file |
	file := FileReference newTempFilePrefix: 'docker' suffix: '.sock'.
	file ensureCreateFile.
	[ self should: [ (self clientAt: 'unix://' , file fullName) version ] raise: TCDockerNotFound ] ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
TCDockerClientTest >> testRefusedRequest [

	self should: [ TCDockerClient new detailsOfContainer: 'no-such-container' ] raise: TCDockerError withExceptionDo: [ :error |
			self assert: error isNotFound.
			self assert: (error messageText includesSubstring: 'no-such-container') ]
]

{ #category : 'tests' }
TCDockerClientTest >> testSomethingThatDoesNotAnswer [
	"The system accepts the connection, and nobody reads what comes."

	self
		should: [ self clientOfListener version ]
		raise: TCDockerNotAnswering
		withExceptionDo: [ :error | self assert: (error messageText includesSubstring: '1 seconds') ]
]

{ #category : 'tests' }
TCDockerClientTest >> testSomethingThatIsNotDocker [

	| client |
	client := self clientOfListener.
	[
		(listener waitForAcceptFor: 5)
			sendData: 'hello, I speak something else<n><n>' expandMacros;
			destroy ] fork.
	self should: [ client version ] raise: TCDockerNotAnswering
]

{ #category : 'tests' }
TCDockerClientTest >> testVersion [

	self assert: (TCDockerClient new version includesKey: 'ApiVersion')
]

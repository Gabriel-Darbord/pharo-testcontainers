"
I test the description of a container and what one asks from a running one, with a real Docker. My containers are removed by TCTestService, as those of any test.
"
Class {
	#name : 'TCContainerTest',
	#superclass : 'TCDockerTestCase',
	#category : 'Testcontainers-Tests-Containers',
	#package : 'Testcontainers-Tests',
	#tag : 'Containers'
}

{ #category : 'helpers' }
TCContainerTest >> alpine [
	"A container that does nothing, for a time longer than any test."

	^ (TCContainer image: TCTestImages alpine) command: #( 'sleep' '600' )
]

{ #category : 'helpers' }
TCContainerTest >> nginx [

	^ (TCContainer image: TCTestImages nginx) exposePort: 80
]

{ #category : 'tests - describing' }
TCContainerTest >> testCommand [

	| container |
	container := (TCContainer image: TCTestImages alpine)
		             command: 'echo to the output; echo to the errors >&2; sleep 600';
		             waitForLog: 'to the errors';
		             start.
	self assert: container log output equals: 'to the output<l>' expandMacros.
	self assert: container log errorOutput equals: 'to the errors<l>' expandMacros
]

{ #category : 'tests - running' }
TCContainerTest >> testContainerRemovedByAnotherDoesNotRun [

	| container |
	container := self alpine start.
	self assert: container isRunning.
	TCSession current client removeContainer: container id.
	self deny: container isRunning
]

{ #category : 'tests - using' }
TCContainerTest >> testContentsOfFileThroughALink [

	| container |
	container := self alpine
		             command:
			             'ln -s ../etc/os-release /tmp/link; ln -s /tmp/link /tmp/second; ln -s /nowhere /tmp/broken; echo ready; sleep 600';
		             waitForLog: 'ready';
		             start.
	#( '/etc/os-release' '/tmp/link' '/tmp/second' ) do: [ :each |
			self assert: (container contentsOfFile: each) asString equals: (container run: {
						 'cat'.
						 each }) output ].
	self
		should: [ container contentsOfFile: '/tmp/broken' ]
		raise: TCDockerError
		whoseDescriptionIncludes: 'nowhere'
		description: 'broken link'
]

{ #category : 'tests - using' }
TCContainerTest >> testContentsOfWhatIsNoFile [

	| container |
	container := self alpine
		             command: 'mkfifo /pipe; echo ready; sleep 600';
		             waitForLog: 'ready';
		             start.
	#( '/etc' '/pipe' ) do: [ :each |
			self
				should: [ container contentsOfFile: each ]
				raise: TCError
				whoseDescriptionIncludes: 'is no file in the container'
				description: each ].
	self should: [ container contentsOfFile: '/nothing' ] raise: TCDockerError
]

{ #category : 'tests - describing' }
TCContainerTest >> testCopyBytesAndText [

	| container |
	container := self alpine
		             copy: 'héllo' to: '/some/new directory/text';
		             copy: #[ 0 255 10 ] to: '/bytes';
		             copy: '#!/bin/sh<l>echo it runs' expandMacros to: '/program' mode: 8r755;
		             start.
	self assert: (container run: #( 'cat' '/some/new directory/text' )) output equals: 'héllo'.
	self assert: (container contentsOfFile: '/bytes') equals: #[ 0 255 10 ].
	self assert: (container run: #( '/program' )) output equals: 'it runs<l>' expandMacros
]

{ #category : 'tests - describing' }
TCContainerTest >> testCopyDirectory [

	| directory container |
	directory := FileSystem memory root / 'configuration'.
	(directory / 'inner') ensureCreateDirectory.
	directory / 'one' writeStreamDo: [ :stream | stream << '1' ].
	directory / 'inner' / 'two' writeStreamDo: [ :stream | stream << '2' ].
	container := self alpine
		             copyFile: directory to: '/etc/mine';
		             copyFile: directory / 'one' to: '/etc/first';
		             start.
	self assert: (container run: 'cat /etc/mine/one /etc/mine/inner/two /etc/first') output equals: '121'
]

{ #category : 'tests - describing' }
TCContainerTest >> testCopyDirectoryWithItsModes [
	"A program stays one, and a directory without files is there too. The mode of a directory that the container already has does not change."

	| directory container |
	directory := FileReference newTempFilePrefix: 'testcontainers' suffix: ''.
	container := self alpine.
	[
		(directory / 'sub' / 'empty') ensureCreateDirectory.
		directory / 'tool.sh' writeStreamDo: [ :stream |
				stream
					<< '#!/bin/sh';
					lf;
					<< 'echo it runs' ].
		directory / 'tool.sh' permissions: (FileSystemPermission posixPermissions: 8r750).
		directory / 'sub' permissions: (FileSystemPermission posixPermissions: 8r700).
		container
			copyFile: directory to: '/data';
			copyFile: directory to: '/tmp';
			copyFile: directory / 'tool.sh' to: '/tool';
			copyFile: directory / 'sub' / 'empty' to: '/nothing' ] ensure: [ directory ensureDeleteAll ].
	container start.
	self assert: (container run: #( '/tool' )) output equals: 'it runs<l>' expandMacros.
	self assert: (container run: #( '/data/tool.sh' )) isSuccess.
	self
		assert:
			(container run: #( 'stat' '-c' '%a %F' '/tool' '/data/tool.sh' '/data/sub' '/data/sub/empty' '/nothing' '/tmp' )) log lines
				asArray
		equals: #( '750 regular file' '750 regular file' '700 directory' '755 directory' '755 directory' '1777 directory' )
]

{ #category : 'tests - describing' }
TCContainerTest >> testCopyToALongPath [

	| path container |
	path := '/' , ('directory/' repeat: 20).
	container := self alpine
		             copy: 'deep' to: path , 'file';
		             start.
	self assert: (container contentsOfFile: path , 'file') equals: 'deep' asByteArray
]

{ #category : 'tests - describing' }
TCContainerTest >> testCustomize [

	| container |
	container := self alpine
		             customize: [ :request |
				             request at: 'Hostname' put: 'by-hand'.
				             request at: 'Labels' put: Dictionary new ];
		             start.
	self assert: (container run: #( 'hostname' )) output equals: 'by-hand<l>' expandMacros.
	self assertCollection: (TCSession current client containersLabelled: TCSession current label) includesAll: { container id }
]

{ #category : 'tests - describing' }
TCContainerTest >> testEntrypointAndEnvironment [

	| container |
	container := (TCContainer image: TCTestImages alpine)
		             entrypoint: 'echo $GREETING $NUMBER; sleep 600';
		             environmentAt: 'GREETING' put: 'a=b c';
		             environmentAt: 'NUMBER' put: 42;
		             waitForLog: '42';
		             start.
	self assert: container log output equals: 'a=b c 42<l>' expandMacros
]

{ #category : 'tests - describing' }
TCContainerTest >> testImageNameNeedsAVersion [

	self should: [ TCContainer image: 'redis' ] raise: TCError.
	self should: [ TCContainer image: 'localhost:5000/redis' ] raise: TCError.
	{ 'redis:8'. 'localhost:5000/redis:8'. 'redis@sha256:0123' } do: [ :each |
		self assert: (TCContainer image: each) image equals: each ]
]

{ #category : 'tests - describing' }
TCContainerTest >> testImageThatDoesNotExist [

	self should: [ (TCContainer image: 'pharo-testcontainers/no-such-image:1.0') start ] raise: TCImageNotFound
]

{ #category : 'tests - describing' }
TCContainerTest >> testLabels [

	| container labels |
	container := self alpine
		             labelAt: 'purpose' put: 'a test';
		             start.
	labels := (container details at: 'Config') at: 'Labels'.
	self assert: (labels at: 'purpose') equals: 'a test'.
	self assert: (labels at: 'org.testcontainers') equals: 'true'.
	self assert: (labels at: 'org.testcontainers.session-id') equals: TCSession current id.
	self should: [ container labelAt: 'org.testcontainers.session-id' put: 'other' ] raise: TCError
]

{ #category : 'tests - describing' }
TCContainerTest >> testLabelsInAnotherSpellingAreKept [

	| container found |
	container := (TCContainer image: TCTestImages alpine)
		             command: 'sleep 600';
		             customize: [ :request | request at: 'labels' put: { ('com.example.one' -> '1') } asDictionary ];
		             customize: [ :request | request at: 'Labels' put: { ('com.example.two' -> '2') } asDictionary ];
		             start.
	found := (container details at: 'Config') at: 'Labels'.
	self assert: (found at: 'com.example.one') equals: '1'.
	self assert: (found at: 'com.example.two') equals: '2'.
	self assert: (found includesKey: 'org.testcontainers.session-id')
]

{ #category : 'tests - describing' }
TCContainerTest >> testLabelsOfCustomizations [

	| container labels |
	container := self alpine
		             customize: [ :request | request at: 'Labels' put: { ('com.example.team' -> 'red') } asDictionary ];
		             start.
	labels := (container details at: 'Config') at: 'Labels'.
	self assert: (labels at: 'com.example.team') equals: 'red'.
	self assert: (labels at: 'org.testcontainers.session-id') equals: TCSession current id
]

{ #category : 'tests - describing' }
TCContainerTest >> testMount [

	| directory container |
	directory := (Smalltalk imageDirectory / UUID new asString) ensureCreateDirectory.
	[
		directory / 'given' writeStreamDo: [ :stream | stream << 'from here' ].
		container := self alpine
			             mount: directory at: '/shared';
			             start.
		self assert: (container run: 'cat /shared/given') output equals: 'from here' ] ensure: [ directory ensureDeleteAll ]
]

{ #category : 'tests - describing' }
TCContainerTest >> testNetworkAliases [

	| network server client |
	network := TCNetwork new.
	server := self nginx
		          copy: 'hello' to: '/usr/share/nginx/html/index.html';
		          network: network alias: 'web';
		          network: network alias: 'www';
		          start.
	client := self alpine
		          network: network;
		          start.
	#( 'http://web' 'http://www' ) do: [ :each |
			self
				assert: (client run: {
							 'wget'.
							 '-qO-'.
							 each }) output
				equals: 'hello' ].
	self assert: (self urlOf: server) retrieveContents equals: 'hello'
]

{ #category : 'tests - running' }
TCContainerTest >> testNotStarted [

	| container |
	container := self alpine.
	container stop.
	self deny: container isRunning.
	self should: [ container log ] raise: TCContainerNotStarted.
	self should: [ container host ] raise: TCContainerNotStarted
]

{ #category : 'tests - running' }
TCContainerTest >> testPortIsNoneThatProgramsGet [
	"macOS and Windows give their programs the ports from 49152 on. A Docker in a virtual machine does not see that such a port is taken, and the test would talk to that program."

	| container |
	container := (TCContainer image: TCTestImages alpine)
		             command: 'echo up; sleep 600';
		             exposePort: 80;
		             exposePort: 81;
		             waitForLog: 'up';
		             start.
	self deny: (container portFor: 80) equals: (container portFor: 81).
	#( 80 81 ) do: [ :each |
		self assert: ((container portFor: each) between: 32768 and: 49151) description: (container portFor: each) asString ]
]

{ #category : 'tests - running' }
TCContainerTest >> testPortThatIsNotExposed [

	| container |
	container := self nginx start.
	self
		should: [ container portFor: 81 ]
		raise: TCError
		withExceptionDo: [ :error | self assert: (error messageText includesSubstring: 'exposePort:') ]
]

{ #category : 'tests - running' }
TCContainerTest >> testPortsAreChosenByDocker [
	"Two containers with the same port at the same time."

	| first second |
	first := self nginx start.
	second := self nginx start.
	self deny: (first portFor: 80) equals: (second portFor: 80).
	self denyEmpty: (self urlOf: first) retrieveContents.
	self denyEmpty: (self urlOf: second) retrieveContents
]

{ #category : 'tests - describing' }
TCContainerTest >> testReservedLabelInAnotherSpelling [
	"Docker reads the names of its fields in capital or small letters, and the long s as an s. A label Ryuk obeys must not come in that way."

	{
		'Labels'.
		'labels'.
		'LABELS'.
		#labels.
		('label' , (String with: (Character value: 16r17F))) } do: [ :each |
			self
				should: [
						(TCContainer image: TCTestImages alpine)
							command: 'sleep 600';
							customize: [ :request | request at: each put: { ('org.testcontainers.ryuk' -> 'true') } asDictionary ];
							start ]
				raise: TCError
				withExceptionDo: [ :error | self assert: (error messageText includesSubstring: 'reserved') ] ]
]

{ #category : 'tests - describing' }
TCContainerTest >> testReservedLabelsAreRefusedInCustomizations [
	"Ryuk would leave a container with this label alone."

	| container |
	container := self alpine customize: [ :request |
		             request at: 'Labels' put: { ('org.testcontainers.ryuk' -> 'true') } asDictionary ].
	self
		should: [ container start ]
		raise: TCError
		withExceptionDo: [ :error | self assert: (error messageText includesSubstring: 'org.testcontainers.ryuk') ].
	self deny: container isStarted
]

{ #category : 'tests - running' }
TCContainerTest >> testRun [

	| container result |
	container := self alpine start.
	result := container run: 'echo out; echo err >&2; exit 3'.
	self deny: result isSuccess.
	self assert: result exitCode equals: 3.
	self assert: result output equals: 'out<l>' expandMacros.
	self assert: result errorOutput equals: 'err<l>' expandMacros.
	self assert: (container run: #( 'echo' '$HOME *' )) output equals: '$HOME *<l>' expandMacros.
	self assert: (container run: #( 'no-such-program' )) exitCode equals: 127
]

{ #category : 'tests - running' }
TCContainerTest >> testRunMuchOutput [

	self assert: (self alpine start run: 'yes | head -n 1000000') output size equals: 2000000
]

{ #category : 'tests - describing' }
TCContainerTest >> testSecondCopyToAPathReplacesTheFirst [

	| container |
	container := self alpine
		             copy: 'first' to: '/file';
		             copy: 'second' to: '/file';
		             start.
	self assert: (container contentsOfFile: '/file') equals: 'second' asByteArray
]

{ #category : 'tests - describing' }
TCContainerTest >> testSeveralPorts [

	| container |
	container := self alpine
		             command: 'nc -lk -p 81 -e echo first & nc -lk -p 82 -e echo second';
		             exposePort: 81;
		             exposePort: 82;
		             exposePort: '53/udp';
		             start.
	self deny: (container portFor: 81) equals: (container portFor: 82).
	self assert: (container portFor: '53/udp') isInteger
]

{ #category : 'tests - running' }
TCContainerTest >> testStartedTwiceAtOnce [
	"The second process waits until the container is ready, and gets the same one."

	| container requests identifiers ended |
	requests := 0.
	identifiers := OrderedCollection new.
	ended := Semaphore new.
	container := self alpine customize: [ :request |
			             requests := requests + 1.
			             200 milliSeconds wait ].
	2 timesRepeat: [
			[
				container start.
				identifiers add: container id.
				ended signal ] fork ].
	2 timesRepeat: [ ended wait ].
	self assert: requests equals: 1.
	self assert: identifiers asSet size equals: 1
]

{ #category : 'tests - running' }
TCContainerTest >> testStop [

	| container client id |
	container := self alpine start.
	id := container id.
	client := TCSession current client.
	self assert: container isRunning.
	container stop.
	self deny: container isRunning.
	self deny: container isStarted.
	self should: [ container id ] raise: TCContainerNotStarted.
	self should: [ client detailsOfContainer: id ] raise: TCDockerError.
	container stop.
	container start.
	self deny: container id equals: id
]

{ #category : 'tests - describing' }
TCContainerTest >> testTwoNetworks [

	| front back gateway |
	front := TCNetwork new.
	back := TCNetwork new.
	gateway := self nginx
		           network: front alias: 'gateway';
		           network: back alias: 'inside';
		           start.
	self assert: ((self alpine
			  network: front;
			  start) run: #( 'nc' '-z' 'gateway' '80' )) isSuccess.
	self assert: ((self alpine
			  network: back;
			  start) run: #( 'nc' '-z' 'inside' '80' )) isSuccess.
	self assert: gateway isRunning
]

{ #category : 'helpers' }
TCContainerTest >> urlOf: aContainer [

	^ ('http://' , (aContainer addressFor: 80)) asZnUrl
]

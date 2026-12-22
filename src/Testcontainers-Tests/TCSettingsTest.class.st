"
I test TCSettings with a dictionary in place of the environment variables.
"
Class {
	#name : 'TCSettingsTest',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-Docker',
	#package : 'Testcontainers-Tests',
	#tag : 'Docker'
}

{ #category : 'tests' }
TCSettingsTest >> testDefaults [

	| settings |
	settings := TCSettings on: Dictionary new.
	self deny: settings reaperDisabled.
	self deny: settings reaperPrivileged.
	self deny: settings skipWithoutDocker.
	self assert: settings containerHost isNil.
	self assert: settings reaperSocketPath isNil.
	self assert: (settings reaperImage includesSubstring: '@sha256:')
]

{ #category : 'tests' }
TCSettingsTest >> testEmptyVariableCountsAsNotSet [

	| settings |
	settings := TCSettings on: { ('TESTCONTAINERS_HOST_OVERRIDE' -> '') } asDictionary.
	self assert: settings containerHost isNil
]

{ #category : 'tests' }
TCSettingsTest >> testVariables [

	| settings |
	settings := TCSettings on: {
			            ('TESTCONTAINERS_RYUK_DISABLED' -> 'true').
			            ('TESTCONTAINERS_RYUK_PRIVILEGED' -> 'TRUE').
			            ('TESTCONTAINERS_WITHOUT_DOCKER' -> 'skip').
			            ('TESTCONTAINERS_HOST_OVERRIDE' -> 'docker.example').
			            ('TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE' -> '/run/docker.sock').
			            ('RYUK_CONTAINER_IMAGE' -> 'mirror.example/ryuk:0.14.0') } asDictionary.
	self assert: settings reaperDisabled.
	self assert: settings reaperPrivileged.
	self assert: settings skipWithoutDocker.
	self assert: settings containerHost equals: 'docker.example'.
	self assert: settings reaperSocketPath equals: '/run/docker.sock'.
	self assert: settings reaperImage equals: 'mirror.example/ryuk:0.14.0'
]

{ #category : 'tests' }
TCSettingsTest >> testWhatIsSetFromTheImageWins [

	| settings |
	settings := TCSettings on: { ('TESTCONTAINERS_RYUK_DISABLED' -> 'true') } asDictionary.
	settings reaperDisabled: false.
	self deny: settings reaperDisabled
]

"
I hold what a user can choose. Each setting comes from an environment variable, with the name the other Testcontainers projects give it when they have the same one, and can be replaced from the image:

	TCSettings current skipWithoutDocker: true

`TCSettings reset` returns to the environment variables.
"
Class {
	#name : 'TCSettings',
	#superclass : 'Object',
	#instVars : [
		'environment',
		'overrides'
	],
	#classInstVars : [
		'current'
	],
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'accessing' }
TCSettings class >> current [

	^ current ifNil: [ current := self new ]
]

{ #category : 'instance creation' }
TCSettings class >> on: anEnvironment [
	"For tests: anEnvironment is a dictionary in place of the environment variables."

	^ self new
		  environment: anEnvironment;
		  yourself
]

{ #category : 'class initialization' }
TCSettings class >> reset [
	"Forget what was set from the image, so that the environment variables count again."

	current := nil
]

{ #category : 'accessing' }
TCSettings class >> use: aSettings during: aBlock [
	"For tests: aSettings are the current ones while aBlock runs."

	| previous |
	previous := current.
	current := aSettings.
	^ aBlock ensure: [ current := previous ]
]

{ #category : 'accessing' }
TCSettings >> containerHost [
	"The name or address under which this image reaches the ports of containers, or nil to let the host choose."

	^ overrides at: #containerHost ifAbsent: [ self variable: 'TESTCONTAINERS_HOST_OVERRIDE' ]
]

{ #category : 'accessing' }
TCSettings >> containerHost: aString [

	overrides at: #containerHost put: aString
]

{ #category : 'accessing' }
TCSettings >> environment [

	^ environment ifNil: [ OSEnvironment current ]
]

{ #category : 'accessing' }
TCSettings >> environment: aDictionary [

	environment := aDictionary
]

{ #category : 'initialization' }
TCSettings >> initialize [

	super initialize.
	overrides := Dictionary new
]

{ #category : 'private' }
TCSettings >> isSwitchedOn: aName [

	^ #( 'true' 'yes' 't' 'y' '1' ) includes: ((self variable: aName) ifNil: [ '' ]) asLowercase
]

{ #category : 'accessing' }
TCSettings >> reaperDisabled [
	"Whether containers are started without Ryuk. Then nothing removes them when the image dies without quitting."

	^ overrides at: #reaperDisabled ifAbsent: [ self isSwitchedOn: 'TESTCONTAINERS_RYUK_DISABLED' ]
]

{ #category : 'accessing' }
TCSettings >> reaperDisabled: aBoolean [

	overrides at: #reaperDisabled put: aBoolean
]

{ #category : 'accessing' }
TCSettings >> reaperImage [

	^ overrides at: #reaperImage ifAbsent: [
			  (self variable: 'RYUK_CONTAINER_IMAGE') ifNil: [
				  'testcontainers/ryuk:0.14.0@sha256:7c1a8a9a47c780ed0f983770a662f80deb115d95cce3e2daa3d12115b8cd28f0' ] ]
]

{ #category : 'accessing' }
TCSettings >> reaperImage: anImageName [

	overrides at: #reaperImage put: anImageName
]

{ #category : 'accessing' }
TCSettings >> reaperPrivileged [
	"Whether Ryuk runs in a privileged container, which some systems ask for before it may use the socket of Docker."

	^ overrides at: #reaperPrivileged ifAbsent: [ self isSwitchedOn: 'TESTCONTAINERS_RYUK_PRIVILEGED' ]
]

{ #category : 'accessing' }
TCSettings >> reaperPrivileged: aBoolean [

	overrides at: #reaperPrivileged put: aBoolean
]

{ #category : 'accessing' }
TCSettings >> reaperSocketPath [
	"The path of the socket of Docker on the machine where Docker runs, or nil to let the host choose."

	^ overrides at: #reaperSocketPath ifAbsent: [ self variable: 'TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE' ]
]

{ #category : 'accessing' }
TCSettings >> reaperSocketPath: aPath [

	overrides at: #reaperSocketPath put: aPath
]

{ #category : 'accessing' }
TCSettings >> skipWithoutDocker [
	"Whether a test that needs a container is skipped when there is no Docker. It fails by default, so that a build without Docker does not pass by accident."

	^ overrides
		  at: #skipWithoutDocker
		  ifAbsent: [ ((self variable: 'TESTCONTAINERS_WITHOUT_DOCKER') ifNil: [ 'fail' ]) sameAs: 'skip' ]
]

{ #category : 'accessing' }
TCSettings >> skipWithoutDocker: aBoolean [

	overrides at: #skipWithoutDocker put: aBoolean
]

{ #category : 'private' }
TCSettings >> variable: aName [
	"A variable that is set to nothing counts as not set."

	^ self environment at: aName ifPresent: [ :value | value ifEmpty: [ nil ] ] ifAbsent: [ nil ]
]

"
I am the result of a command that ran in a container.

	| result |
	result := container run: #( 'ls' '/etc' ).
	result isSuccess.
	result exitCode.
	result output
"
Class {
	#name : 'TCCommandResult',
	#superclass : 'Object',
	#instVars : [
		'command',
		'exitCode',
		'log'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

{ #category : 'accessing' }
TCCommandResult >> command [

	^ command
]

{ #category : 'accessing' }
TCCommandResult >> command: aCollection [

	command := aCollection
]

{ #category : 'accessing' }
TCCommandResult >> errorOutput [

	^ log errorOutput
]

{ #category : 'accessing' }
TCCommandResult >> exitCode [

	^ exitCode
]

{ #category : 'accessing' }
TCCommandResult >> exitCode: anInteger [

	exitCode := anInteger
]

{ #category : 'testing' }
TCCommandResult >> isSuccess [

	^ exitCode = 0
]

{ #category : 'accessing' }
TCCommandResult >> log [

	^ log
]

{ #category : 'accessing' }
TCCommandResult >> log: anOutput [

	log := anOutput
]

{ #category : 'accessing' }
TCCommandResult >> output [

	^ log output
]

{ #category : 'printing' }
TCCommandResult >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: command;
		nextPutAll: ' -> ';
		print: exitCode;
		nextPut: $)
]

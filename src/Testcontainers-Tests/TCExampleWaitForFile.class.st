"
I am the condition that docs/waiting.md shows for writing another one: I wait until a file is in the container.

	container waitFor: (TCExampleWaitForFile new path: '/ready')
"
Class {
	#name : 'TCExampleWaitForFile',
	#superclass : 'TCWait',
	#instVars : [
		'path'
	],
	#category : 'Testcontainers-Tests-Examples',
	#package : 'Testcontainers-Tests',
	#tag : 'Examples'
}

{ #category : 'accessing' }
TCExampleWaitForFile >> description [

	^ 'the file ' , path
]

{ #category : 'testing' }
TCExampleWaitForFile >> isMetBy: aContainer within: seconds [

	^ (aContainer run: {
			   'test'.
			   '-e'.
			   path }) isSuccess
]

{ #category : 'accessing' }
TCExampleWaitForFile >> path: aString [

	path := aString
]

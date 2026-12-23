"
I am a container that lasts a whole run.
"
Class {
	#name : 'TCExampleRunResource',
	#superclass : 'TCExampleResource',
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'testing' }
TCExampleRunResource class >> lastsWholeRun [

	^ true
]

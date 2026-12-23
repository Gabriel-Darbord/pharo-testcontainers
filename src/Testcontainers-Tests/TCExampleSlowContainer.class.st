"
I am a container on a busy machine: Docker needs a second to give the end of my log.

	(TCExampleSlowContainer image: TCTestImages alpine) start
"
Class {
	#name : 'TCExampleSlowContainer',
	#superclass : 'TCContainer',
	#category : 'Testcontainers-Tests-Examples',
	#package : 'Testcontainers-Tests',
	#tag : 'Examples'
}

{ #category : 'accessing' }
TCExampleSlowContainer >> lastLinesOfLog: aNumber [

	1 second wait.
	^ super lastLinesOfLog: aNumber
]

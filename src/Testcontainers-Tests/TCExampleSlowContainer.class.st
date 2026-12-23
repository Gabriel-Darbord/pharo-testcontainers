"
I am a container on a busy machine: Docker needs a second to give the end of my log, and two seconds to say how I am.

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
TCExampleSlowContainer >> details [

	2 seconds wait.
	^ super details
]

{ #category : 'accessing' }
TCExampleSlowContainer >> lastLinesOfLog: aNumber [

	1 second wait.
	^ super lastLinesOfLog: aNumber
]

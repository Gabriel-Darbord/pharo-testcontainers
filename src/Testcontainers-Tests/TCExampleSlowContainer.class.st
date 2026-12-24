"
I am a container on a busy machine: Docker needs a second to give the end of my log, and two seconds to say how I am, unless my delay is another one.

	(TCExampleSlowContainer image: TCTestImages alpine) start
"
Class {
	#name : 'TCExampleSlowContainer',
	#superclass : 'TCContainer',
	#instVars : [
		'delay'
	],
	#category : 'Testcontainers-Tests-Examples',
	#package : 'Testcontainers-Tests',
	#tag : 'Examples'
}

{ #category : 'accessing' }
TCExampleSlowContainer >> delay: aDuration [

	delay := aDuration
]

{ #category : 'accessing' }
TCExampleSlowContainer >> details [

	delay wait.
	^ super details
]

{ #category : 'initialization' }
TCExampleSlowContainer >> initialize [

	super initialize.
	delay := 2 seconds
]

{ #category : 'accessing' }
TCExampleSlowContainer >> lastLinesOfLog: aNumber [

	1 second wait.
	^ super lastLinesOfLog: aNumber
]

"
I am signaled when a container was started and did not become ready. My message says what was waited for and ends with the last lines of the log of the container. My subclasses say why: TCContainerStopped and TCWaitTimedOut.

	[ (TCContainer image: 'alpine:3.25.1') command: #( 'false' ); waitForLog: 'ready'; start ]
		on: TCContainerNotReady
		do: [ :error | error messageText ]
"
Class {
	#name : 'TCContainerNotReady',
	#superclass : 'TCError',
	#instVars : [
		'container'
	],
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

{ #category : 'signaling' }
TCContainerNotReady class >> signalFor: aContainer waitingFor: aWait what: aString [
	"aString says what happened, after the name of the container."

	^ self new
		  container: aContainer;
		  signal: (String streamContents: [ :stream |
						   stream << 'The container of ' << aContainer image << aString << '. It waited for ' << aWait description << '.'.
						   aWait observation ifNotNil: [ :observation | stream << ' The last time: ' << observation << '.' ].
						   stream
							   lf;
							   << aContainer endOfLog ])
]

{ #category : 'accessing' }
TCContainerNotReady >> container [

	^ container
]

{ #category : 'accessing' }
TCContainerNotReady >> container: aContainer [

	container := aContainer
]

"
I am signaled when a container is not ready at the end of the time limit, and Docker does not say that it stopped.

	[ (TCContainer image: 'alpine:3.25.1')
		command: #( 'sleep' '60' );
		waitFor: ((TCWaitForLog line: 'ready') timeLimit: 1 second);
		start ]
		on: TCWaitTimedOut
		do: [ :error | error messageText ]
"
Class {
	#name : 'TCWaitTimedOut',
	#superclass : 'TCContainerNotReady',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

{ #category : 'signaling' }
TCWaitTimedOut class >> signalFor: aContainer waitingFor: aWait after: aDuration [

	^ self signalFor: aContainer waitingFor: aWait what: ' was not ready within ' , aDuration humanReadablePrintString
]

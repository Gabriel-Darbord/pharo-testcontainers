"
I am signaled when a container runs and is still not ready at the end of the time limit.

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

	^ self signalFor: aContainer waitingFor: aWait what: ' runs, but was not ready within ' , aDuration humanReadablePrintString
]

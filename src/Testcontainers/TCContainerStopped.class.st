"
I am signaled when a container stops while one waits until it is ready. I am signaled at once, not at the end of the time limit.

	[ (TCContainer image: 'alpine:3.25.1') command: #( 'false' ); waitForLog: 'ready'; start ]
		on: TCContainerStopped
		do: [ :error | error messageText ]
"
Class {
	#name : 'TCContainerStopped',
	#superclass : 'TCContainerNotReady',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

{ #category : 'signaling' }
TCContainerStopped class >> signalFor: aContainer waitingFor: aWait [

	| exitCode |
	exitCode := (aContainer details at: 'State') at: 'ExitCode'.
	^ self signalFor: aContainer waitingFor: aWait what: (' stopped with the exit code {1} before it was ready' format: { exitCode })
]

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

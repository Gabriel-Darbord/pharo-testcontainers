"
I am signaled when Docker refuses a request. I hold the HTTP status of its answer, and my message is the one of Docker.

	[ TCDockerClient new detailsOfContainer: 'no-such-container' ]
		on: TCDockerError
		do: [ :error | error isNotFound ]
"
Class {
	#name : 'TCDockerError',
	#superclass : 'TCError',
	#instVars : [
		'status'
	],
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

{ #category : 'signaling' }
TCDockerError class >> signalStatus: anInteger message: aString [

	^ self new
		  status: anInteger;
		  signal: aString
]

{ #category : 'testing' }
TCDockerError >> isConflict [
	"What was asked does not fit the state of the container, which for example stopped or is already being removed."

	^ status = 409
]

{ #category : 'testing' }
TCDockerError >> isNotFound [

	^ status = 404
]

{ #category : 'accessing' }
TCDockerError >> status [

	^ status
]

{ #category : 'accessing' }
TCDockerError >> status: anInteger [

	status := anInteger
]

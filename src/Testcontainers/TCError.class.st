"
I am the superclass of the errors this library signals. My message says what happened and, when something can be done about it, what to do.

	[ (TCContainer image: 'alpine:3.25.1') start ]
		on: TCError
		do: [ :error | error messageText ]
"
Class {
	#name : 'TCError',
	#superclass : 'Error',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

{ #category : 'testing' }
TCError >> isDockerUnavailable [

	^ false
]

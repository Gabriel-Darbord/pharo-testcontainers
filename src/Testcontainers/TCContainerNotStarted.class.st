"
I am signaled when something is asked from a container that only a started one can answer. The container was never started, was stopped, or was started before the image was saved and opened again.

	[ (TCContainer image: 'redis:8.12.2') exposePort: 6379; portFor: 6379 ]
		on: TCContainerNotStarted
		do: [ :error | error messageText ]
"
Class {
	#name : 'TCContainerNotStarted',
	#superclass : 'TCError',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

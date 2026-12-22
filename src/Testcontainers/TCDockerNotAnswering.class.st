"
I am signaled when something accepts a connection where Docker should be, and does not answer a request in time. Docker is still starting, is blocked, or something else listens there.

	[ TCDockerClient new version ]
		on: TCDockerNotAnswering
		do: [ :error | error messageText ]
"
Class {
	#name : 'TCDockerNotAnswering',
	#superclass : 'TCDockerUnavailable',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

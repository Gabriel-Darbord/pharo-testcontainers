"
I am signaled when nothing accepts a connection where Docker should be: it is not installed, it is not started, or its address is wrong.

	[ (TCDockerClient on: (TCDockerHost url: 'unix:///nowhere.sock' origin: 'an example')) version ]
		on: TCDockerNotFound
		do: [ :error | error messageText ]
"
Class {
	#name : 'TCDockerNotFound',
	#superclass : 'TCDockerUnavailable',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

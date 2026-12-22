"
I wait until a command in a container ends with the exit code 0.

	container waitFor: (TCWaitForCommand command: #( 'redis-cli' 'ping' ))
"
Class {
	#name : 'TCWaitForCommand',
	#superclass : 'TCWait',
	#instVars : [
		'command'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

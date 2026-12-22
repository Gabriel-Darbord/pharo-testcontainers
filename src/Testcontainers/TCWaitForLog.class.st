"
I wait until enough lines of the log of a container hold a text, or match a regular expression.

	container waitFor: (TCWaitForLog line: 'ready to accept connections').
	container waitFor: ((TCWaitForLog line: 'Waiting for connections') times: 2).
	container waitFor: (TCWaitForLog regex: 'started in \d+ ms')
"
Class {
	#name : 'TCWaitForLog',
	#superclass : 'TCWait',
	#instVars : [
		'description',
		'condition',
		'times'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

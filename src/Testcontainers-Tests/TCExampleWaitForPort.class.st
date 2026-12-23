"
I wait for a port as when Docker is too busy to close a connection that leads to nothing: for me, each connection stays open.

	container waitFor: (TCExampleWaitForPort on: 80)
"
Class {
	#name : 'TCExampleWaitForPort',
	#superclass : 'TCWaitForPort',
	#category : 'Testcontainers-Tests-Examples',
	#package : 'Testcontainers-Tests',
	#tag : 'Examples'
}

{ #category : 'private' }
TCExampleWaitForPort >> isOpenOn: aHost port: aPort within: seconds after: aNumber [

	^ true
]

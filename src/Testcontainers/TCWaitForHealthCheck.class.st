"
I wait until the health check of an image says that the container is healthy. An image without a health check is an error at once.

	container waitFor: TCWaitForHealthCheck new
"
Class {
	#name : 'TCWaitForHealthCheck',
	#superclass : 'TCWait',
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

{ #category : 'accessing' }
TCWaitForHealthCheck >> description [

	^ 'the success of its health check'
]

{ #category : 'testing' }
TCWaitForHealthCheck >> isMetBy: aContainer within: seconds [

	| health |
	health := (aContainer details at: 'State') at: 'Health' ifAbsent: [ self signalNoHealthCheckIn: aContainer ].
	^ (health at: 'Status') = 'healthy' or: [ self notYet: 'its state was ' , (health at: 'Status') ]
]

{ #category : 'private' }
TCWaitForHealthCheck >> signalNoHealthCheckIn: aContainer [

	^ TCError signal: (String streamContents: [ :stream |
				   stream << 'The image ' << aContainer image
				   <<
				   ' has no health check to wait for. Wait for something else, such as a port or a command, or add a health check with #customize:.' ])
]

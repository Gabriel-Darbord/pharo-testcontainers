"
I wait until a container answers an HTTP request. A status from 200 to 299 is the answer waited for, unless one says otherwise.

	container waitFor: (TCWaitForHttp path: '/health' port: 8080).
	container waitFor: ((TCWaitForHttp path: '/' port: 8080) status: 401).
	container waitFor: ((TCWaitForHttp path: '/' port: 8080)
		condition: [ :response | response contents includesSubstring: 'green' ])
"
Class {
	#name : 'TCWaitForHttp',
	#superclass : 'TCWait',
	#instVars : [
		'port',
		'path',
		'condition'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

"
I am a service with the two methods a new one needs, and nothing else.

	TCExampleService new start; port
"
Class {
	#name : 'TCExampleService',
	#superclass : 'TCService',
	#category : 'Testcontainers-Tests-Services',
	#package : 'Testcontainers-Tests',
	#tag : 'Services'
}

{ #category : 'accessing' }
TCExampleService class >> defaultImage [

	^ TCTestImages nginx
]

{ #category : 'accessing' }
TCExampleService >> servicePort [

	^ 80
]

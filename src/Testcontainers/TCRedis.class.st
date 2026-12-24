"
I am a Redis server, without a password.

	| redis |
	redis := TCRedis new start.
	redis url. ""'redis://127.0.0.1:55002'""
	redis stop
"
Class {
	#name : 'TCRedis',
	#superclass : 'TCService',
	#category : 'Testcontainers-Services',
	#package : 'Testcontainers',
	#tag : 'Services'
}

{ #category : 'accessing' }
TCRedis class >> defaultImage [

	^ 'redis:8.12.2@sha256:f0f308ce3b9a22a57e11df9e8d7fdfc48daf4351c3ca3d2c017a2fb0e9df071a'
]

{ #category : 'initialization' }
TCRedis >> initialize [

	super initialize.
	self
		waitFor: (TCWaitForCommand command: #( 'redis-cli' 'ping' ));
		waitFor: (TCWaitForPort on: self servicePort)
]

{ #category : 'accessing' }
TCRedis >> servicePort [

	^ 6379
]

{ #category : 'accessing' }
TCRedis >> url [

	^ self urlWithScheme: 'redis'
]

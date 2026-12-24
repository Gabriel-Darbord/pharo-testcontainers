"
I am a RabbitMQ server. The user and the password are guest by default.

	| rabbit |
	rabbit := TCRabbitMQ new start.
	rabbit url. ""'amqp://guest:guest@127.0.0.1:55004'""
	rabbit stop

The image has no management plugin. For its HTTP API, take an image whose tag ends with -management and expose the port 15672.
"
Class {
	#name : 'TCRabbitMQ',
	#superclass : 'TCService',
	#instVars : [
		'user',
		'password'
	],
	#category : 'Testcontainers-Services',
	#package : 'Testcontainers',
	#tag : 'Services'
}

{ #category : 'accessing' }
TCRabbitMQ class >> defaultImage [

	^ 'rabbitmq:4.4.2-alpine@sha256:7238c0fb55d0f18f338b675113e8d09222a2bf9749cd3bccc74e88a8fae99151'
]

{ #category : 'initialization' }
TCRabbitMQ >> initialize [

	super initialize.
	self
		user: 'guest' password: 'guest';
		waitForLog: 'Server startup complete';
		waitFor: (TCWaitForPort on: self servicePort)
]

{ #category : 'accessing' }
TCRabbitMQ >> password [

	^ password
]

{ #category : 'accessing' }
TCRabbitMQ >> servicePort [

	^ 5672
]

{ #category : 'accessing' }
TCRabbitMQ >> url [
	"It ends without a slash: with one, it would name a virtual host without a name in place of the default one."

	^ self urlWithScheme: 'amqp' user: user password: password
]

{ #category : 'accessing' }
TCRabbitMQ >> user [

	^ user
]

{ #category : 'describing' }
TCRabbitMQ >> user: aUser password: aPassword [

	user := aUser.
	password := aPassword.
	self
		environmentAt: 'RABBITMQ_DEFAULT_USER' put: aUser;
		environmentAt: 'RABBITMQ_DEFAULT_PASS' put: aPassword
]

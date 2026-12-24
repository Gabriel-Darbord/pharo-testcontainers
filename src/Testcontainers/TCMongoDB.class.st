"
I am a MongoDB server, alone and not a replica set. Everybody may use it, unless a user is given.

	| mongo |
	mongo := TCMongoDB new
		user: 'admin' password: 'secret';
		start.
	mongo url. ""'mongodb://admin:secret@127.0.0.1:55003'""
	mongo stop
"
Class {
	#name : 'TCMongoDB',
	#superclass : 'TCService',
	#instVars : [
		'user',
		'password',
		'readiness'
	],
	#category : 'Testcontainers-Services',
	#package : 'Testcontainers',
	#tag : 'Services'
}

{ #category : 'accessing' }
TCMongoDB class >> defaultImage [

	^ 'mongo:9.0.9@sha256:798193aa1672bb8afd04afd2d1cca5db88e9f2f4a269215e984fbb9ecebcdee5'
]

{ #category : 'initialization' }
TCMongoDB >> initialize [

	super initialize.
	readiness := TCWaitForLog line: 'Waiting for connections'.
	self
		waitFor: readiness;
		waitFor: (TCWaitForPort on: self servicePort)
]

{ #category : 'accessing' }
TCMongoDB >> password [

	^ password
]

{ #category : 'accessing' }
TCMongoDB >> servicePort [

	^ 27017
]

{ #category : 'accessing' }
TCMongoDB >> url [

	^ user ifNil: [ self urlWithScheme: 'mongodb' ] ifNotNil: [ self urlWithScheme: 'mongodb' user: user password: password ]
]

{ #category : 'accessing' }
TCMongoDB >> user [

	^ user
]

{ #category : 'describing' }
TCMongoDB >> user: aUser password: aPassword [
	"Create a user with all rights, and refuse the others. The image starts the server once to create the user, and then again."

	user := aUser.
	password := aPassword.
	self
		environmentAt: 'MONGO_INITDB_ROOT_USERNAME' put: aUser;
		environmentAt: 'MONGO_INITDB_ROOT_PASSWORD' put: aPassword.
	readiness times: 2
]

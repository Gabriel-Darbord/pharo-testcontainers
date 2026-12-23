"
I am a container of a known service. I add what a test needs to use it: an image, the condition that says it is ready, and the address to give to a client.

A subclass needs two methods. This one is ready when its port accepts connections:

	TCService << #TCMemcached
		package: 'MyProject-Tests'

	TCMemcached class >> defaultImage
		^ 'memcached:1.6.32'

	TCMemcached >> servicePort
		^ 11211

A test then uses it as any other service:

	memcached := TCMemcached new start.
	MyClient host: memcached host port: memcached port

A subclass adds environment variables, commands or other conditions in #initialize, with the messages of TCContainer. Another version of the service is chosen with #image:.
"
Class {
	#name : 'TCService',
	#superclass : 'TCContainer',
	#category : 'Testcontainers-Services',
	#package : 'Testcontainers',
	#tag : 'Services'
}

{ #category : 'accessing' }
TCService class >> defaultImage [
	"The image to use when the test names none, with its version."

	^ self subclassResponsibility
]

{ #category : 'testing' }
TCService class >> isAbstract [

	^ self == TCService
]

{ #category : 'initialization' }
TCService >> initialize [

	super initialize.
	self image: self class defaultImage.
	self exposePort: self servicePort
]

{ #category : 'accessing' }
TCService >> port [
	"The port of the host for the clients of the service."

	^ self portFor: self servicePort
]

{ #category : 'accessing' }
TCService >> servicePort [
	"The port on which the service listens in its container."

	^ self subclassResponsibility
]

{ #category : 'private' }
TCService >> urlWithScheme: aScheme [

	^ String streamContents: [ :stream | stream << aScheme << '://' << (self addressFor: self servicePort) ]
]

{ #category : 'private' }
TCService >> urlWithScheme: aScheme user: aUser password: aPassword [
	"Characters with a meaning in an address are encoded."

	| encoder |
	encoder := ZnPercentEncoder new.
	^ String streamContents: [ :stream |
			  stream << aScheme << '://' << (encoder encode: aUser) << ':' << (encoder encode: aPassword) << '@'
			  << (self addressFor: self servicePort) ]
]

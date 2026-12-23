"
I am the example of README.md. Change both together.

	TCReadmeTest buildSuite run
"
Class {
	#name : 'TCReadmeTest',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'tests' }
TCReadmeTest >> testVisitsAreCounted [

	| redis client |
	redis := TCRedis new start.
	client := SocketStream openConnectionToHostNamed: redis host port: redis port.
	client sendCommand: 'INCR visits'.
	self assert: client nextLine equals: ':1'.
	client close
]

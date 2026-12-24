"
I am the superclass of the tests that use a real Docker. SUnit gives a test ten seconds, which is not enough on a busy machine: the start of a container does not count, but running commands in it, removing it and running other tests do. A test that is about time says itself how long it may take.

	TCDockerTestCase << #TCMyTest
		package: 'Testcontainers-Tests'
"
Class {
	#name : 'TCDockerTestCase',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-Containers',
	#package : 'Testcontainers-Tests',
	#tag : 'Containers'
}

{ #category : 'accessing' }
TCDockerTestCase class >> defaultTimeLimit [

	^ 2 minutes
]

{ #category : 'testing' }
TCDockerTestCase class >> isAbstract [

	^ self = TCDockerTestCase
]

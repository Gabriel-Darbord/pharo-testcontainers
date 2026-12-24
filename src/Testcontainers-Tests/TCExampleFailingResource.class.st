"
I am a container that is not what its tests need, as an assertion says.
"
Class {
	#name : 'TCExampleFailingResource',
	#superclass : 'TCExampleResource',
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'running' }
TCExampleFailingResource >> prepareContainer: aContainer [

	self assert: (aContainer run: #( 'false' )) isSuccess description: 'the container is prepared'
]

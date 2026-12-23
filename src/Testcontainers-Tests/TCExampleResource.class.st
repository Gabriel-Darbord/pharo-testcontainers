"
I am the container the tests of TCExampleSharedTest share.
"
Class {
	#name : 'TCExampleResource',
	#superclass : 'TCContainerResource',
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'instance creation' }
TCExampleResource >> newContainer [

	^ (TCContainer image: TCTestImages alpine)
		  command: 'echo from the shared container; sleep 600';
		  waitForLog: 'shared';
		  yourself
]

{ #category : 'running' }
TCExampleResource >> prepareContainer: aContainer [

	aContainer run: 'echo x >> /prepared'
]

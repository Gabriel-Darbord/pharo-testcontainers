"
I am a condition that evaluates a block with the container, so that a test says what happens in a look.

	container waitFor: (TCExampleWaitForBlock new block: [ :container | self error: 'on purpose' ])
"
Class {
	#name : 'TCExampleWaitForBlock',
	#superclass : 'TCWait',
	#instVars : [
		'block'
	],
	#category : 'Testcontainers-Tests-Examples',
	#package : 'Testcontainers-Tests',
	#tag : 'Examples'
}

{ #category : 'accessing' }
TCExampleWaitForBlock >> block: aBlock [

	block := aBlock
]

{ #category : 'accessing' }
TCExampleWaitForBlock >> description [

	^ 'the value of a block'
]

{ #category : 'testing' }
TCExampleWaitForBlock >> isMetBy: aContainer within: seconds [

	^ block value: aContainer
]

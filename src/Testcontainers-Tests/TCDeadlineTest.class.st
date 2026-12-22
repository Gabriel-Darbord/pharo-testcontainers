"
I test TCDeadline.
"
Class {
	#name : 'TCDeadlineTest',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-Waiting',
	#package : 'Testcontainers-Tests',
	#tag : 'Waiting'
}

{ #category : 'tests' }
TCDeadlineTest >> testIsOverAfterItsDuration [

	| deadline |
	deadline := TCDeadline in: 20 milliSeconds.
	self deny: deadline isOver.
	30 milliSeconds wait.
	self assert: deadline isOver.
	self assert: deadline secondsLeft equals: 0
]

{ #category : 'tests' }
TCDeadlineTest >> testSecondsLeftGoesDown [

	| deadline |
	deadline := TCDeadline in: 1 minute.
	self assert: (deadline secondsLeft between: 50 and: 60)
]

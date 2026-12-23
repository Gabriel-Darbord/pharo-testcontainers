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
	"The clock of the virtual machine goes forward in steps, of about 16 milliseconds on Linux."

	| deadline |
	deadline := TCDeadline after: 100 milliSeconds.
	self deny: deadline isOver.
	300 milliSeconds wait.
	self assert: deadline isOver.
	self assert: deadline secondsLeft equals: 0
]

{ #category : 'tests' }
TCDeadlineTest >> testSecondsLeftGoesDown [

	| deadline |
	deadline := TCDeadline after: 1 minute.
	self assert: (deadline secondsLeft between: 50 and: 60)
]

"
I am a condition a started container has to meet before it is ready. A container with several of us waits for each in turn, so it is ready when all are met.

My subclasses say how to look at the container once, in #isMetBy:within:. I repeat it until it answers true, the container stops, or my time limit is over.

	container
		waitFor: ((TCWaitForLog line: 'ready') timeLimit: 2 minutes);
		waitFor: (TCWaitForPort on: 5432)
"
Class {
	#name : 'TCWait',
	#superclass : 'Object',
	#instVars : [
		'timeLimit',
		'observation'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

{ #category : 'accessing' }
TCWait >> description [
	"What is waited for, to end a sentence that starts with: it waited for."

	^ self subclassResponsibility
]

{ #category : 'testing' }
TCWait >> isMetBy: aContainer within: seconds [
	"Look at the container once, and answer whether the condition is met. The look itself takes at most the given number of seconds."

	^ self subclassResponsibility
]

{ #category : 'private' }
TCWait >> notYet: aString [
	"Answer that the condition is not met, and remember why."

	observation := aString.
	^ false
]

{ #category : 'accessing' }
TCWait >> observation [
	"What the last look saw, for the message of an error, or nil."

	^ observation
]

{ #category : 'initialization' }
TCWait >> prepare: aContainer [
	"Called when I am given to a container, before it starts. I can add to its description what I need."

	
]

{ #category : 'accessing' }
TCWait >> timeLimit: aDuration [
	"Without a time limit of my own, I use the one of the container."

	timeLimit := aDuration
]

{ #category : 'operations' }
TCWait >> waitUntilReady: aContainer [
	"A container may do what is waited for and end at once. So its state is read before the look at the condition: when it had ended by then, no later look can say more.

	The last look gets a second, even when less is left: cut short, it could not say why the container is not ready."

	| limit deadline |
	limit := timeLimit ifNil: [ aContainer timeLimit ].
	deadline := TCDeadline in: limit.
	[
		| wasRunning |
		wasRunning := aContainer isRunning.
		(self isMetBy: aContainer within: (deadline secondsLeft max: 1)) ifTrue: [ ^ self ].
		wasRunning ifFalse: [ TCContainerStopped signalFor: aContainer waitingFor: self ].
		deadline isOver ifTrue: [ TCWaitTimedOut signalFor: aContainer waitingFor: self after: limit ].
		100 milliSeconds wait ] repeat
]

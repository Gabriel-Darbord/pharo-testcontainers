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

{ #category : 'private' }
TCWait >> isMetBy: aContainer before: aDeadline [
	"Look once, and end the look when the time is over, even when what is looked at goes on answering. The second more leaves the end of the look to this method."

	| seconds |
	seconds := aDeadline secondsLeft.
	^ [ self whileNotStopped: aContainer do: [ self isMetBy: aContainer within: seconds + 1 ] ]
		  valueWithin: seconds seconds
		  onTimeout: [ self lookDidNotEnd ]
]

{ #category : 'testing' }
TCWait >> isMetBy: aContainer within: seconds [
	"Look at the container once, and answer whether the condition is met. I am ended when the time limit is over. The number of seconds is for what has a time limit of its own, such as a connection."

	^ self subclassResponsibility
]

{ #category : 'private' }
TCWait >> lookDidNotEnd [
	"A look that was ended says less than the one before, so what that one saw is kept."

	observation ifNil: [ observation := 'the look did not end in time' ].
	^ false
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
	"A container may do what is waited for and end at once. So its state is read before the look at the condition: when it had ended by then, no later look can say more."

	| limit deadline |
	observation := nil.
	limit := timeLimit ifNil: [ aContainer timeLimit ].
	deadline := TCDeadline after: limit.
	[
		| wasRunning |
		wasRunning := aContainer isRunning.
		(self isMetBy: aContainer before: deadline) ifTrue: [ ^ self ].
		wasRunning ifFalse: [ TCContainerStopped signalFor: aContainer waitingFor: self ].
		deadline isOver ifTrue: [ TCWaitTimedOut signalFor: aContainer waitingFor: self after: limit ].
		100 milliSeconds wait ] repeat
]

{ #category : 'private' }
TCWait >> waitUntilStopped: aContainer [
	"When Docker does not say how the container is, whoever looks at it finds that out too."

	[
		1 second wait.
		[ aContainer isRunning ]
			on: Error
			do: [ true ] ] whileTrue
]

{ #category : 'private' }
TCWait >> whileNotStopped: aContainer do: aBlock [
	"Evaluate aBlock, which looks at the container. A look may never end when the container stops at that moment: Docker then can leave the start of a command without an end. So another process asks for the state of the container, and ends the look some seconds after the container stopped. That is time enough to read a log."

	| process stopped watcher |
	process := Processor activeProcess.
	stopped := TimedOut new.
	watcher := [
		           self waitUntilStopped: aContainer.
		           5 seconds wait.
		           process signalException: stopped ] fork.
	^ [
		  aBlock
			  on: TimedOut
			  do: [ :signal |
					  signal == stopped
						  ifTrue: [ self lookDidNotEnd ]
						  ifFalse: [ signal pass ] ] ] ensure: [ watcher terminate ]
]

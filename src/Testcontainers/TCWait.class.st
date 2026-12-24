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

{ #category : 'testing' }
TCWait >> canBeMetWhenStopped [
	"Whether a container that ended can still be ready for me, because it did what it had to do. A port, an answer or a command needs one that runs."

	^ false
]

{ #category : 'accessing' }
TCWait >> description [
	"What is waited for, to end a sentence that starts with: it waited for."

	^ self subclassResponsibility
]

{ #category : 'private' }
TCWait >> explainErrorsAbout: aContainer before: aDeadline in: aBlock [
	"Docker refuses for example to run a command in a container that stops at this moment. Then the condition is not met yet. Any other error goes to the user, unless the container stopped: that is then the reason, and is what the user has to know."

	^ [
		  aBlock
			  on: TCDockerError
			  do: [ :error | self notYet: error messageText ] ]
		  on: Error
		  do: [ :error |
				  (self isRunning: aContainer before: aDeadline) ifTrue: [ error pass ].
				  self notYet: error description ]
]

{ #category : 'private' }
TCWait >> isMetBy: aContainer before: aDeadline [
	"Look once, and end the look when the time is over, even when what is looked at goes on answering. The second more leaves the end of the look to this method."

	| seconds |
	seconds := aDeadline secondsLeft.
	^ self explainErrorsAbout: aContainer before: aDeadline in: [
			  [ self whileNotStopped: aContainer do: [ self isMetBy: aContainer within: seconds + 1 ] ]
				  valueWithin: seconds seconds
				  onTimeout: [ self lookDidNotEnd ] ]
]

{ #category : 'testing' }
TCWait >> isMetBy: aContainer within: seconds [
	"Look at the container once, and answer whether the condition is met. I am ended when the time limit is over. The number of seconds is for what has a time limit of its own, such as a connection."

	^ self subclassResponsibility
]

{ #category : 'private' }
TCWait >> isRunning: aContainer before: aDeadline [
	"Docker has the time that is left, and at least five seconds, to say how the container is: a busy Docker is slow at the end of a container. When it does not say it, nothing tells that the container stopped."

	^ [ aContainer isRunning ] valueWithin: (aDeadline secondsLeft max: 5) seconds onTimeout: [ true ]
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
	"The state of the container is read after the look, because it can stop meanwhile. What it wrote before it stopped still counts, so a wait for the log then looks once more."

	| limit deadline isMet |
	observation := nil.
	limit := timeLimit ifNil: [ aContainer timeLimit ].
	deadline := TCDeadline after: limit.
	[
		isMet := self isMetBy: aContainer before: deadline.
		(isMet and: [ self canBeMetWhenStopped ]) ifTrue: [ ^ self ].
		(self isRunning: aContainer before: deadline) ifFalse: [
				(self canBeMetWhenStopped and: [ self isMetBy: aContainer before: deadline ]) ifTrue: [ ^ self ].
				TCContainerStopped signalFor: aContainer waitingFor: self ].
		isMet ifTrue: [ ^ self ].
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
	"Evaluate aBlock, which looks at the container. A look may never end when the container stops at that moment: Docker then can leave the start of a command without an end. So another process asks for the state of the container, and ends the look when the container stopped. The log can still be read then, and gets some seconds."

	| process stopped watcher |
	process := Processor activeProcess.
	stopped := TimedOut new.
	watcher := [
		           self waitUntilStopped: aContainer.
		           self canBeMetWhenStopped ifTrue: [ 5 seconds wait ].
		           process signalException: stopped ] fork.
	^ [
		  aBlock
			  on: TimedOut
			  do: [ :signal |
					  signal == stopped
						  ifTrue: [ self lookDidNotEnd ]
						  ifFalse: [ signal pass ] ] ] ensure: [ watcher terminate ]
]

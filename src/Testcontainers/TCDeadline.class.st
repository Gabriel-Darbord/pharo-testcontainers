"
I am a moment after which something is late.

	| deadline |
	deadline := TCDeadline after: 5 seconds.
	deadline secondsLeft.
	deadline isOver
"
Class {
	#name : 'TCDeadline',
	#superclass : 'Object',
	#instVars : [
		'start',
		'duration'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

{ #category : 'instance creation' }
TCDeadline class >> after: aDuration [

	^ self new
		  duration: aDuration;
		  yourself
]

{ #category : 'initialization' }
TCDeadline >> duration: aDuration [

	duration := aDuration
]

{ #category : 'initialization' }
TCDeadline >> initialize [

	super initialize.
	start := Time millisecondClockValue
]

{ #category : 'testing' }
TCDeadline >> isOver [

	^ self secondsLeft = 0
]

{ #category : 'accessing' }
TCDeadline >> secondsLeft [

	^ (duration asMilliSeconds - (Time millisecondsSince: start) max: 0) / 1000.0
]

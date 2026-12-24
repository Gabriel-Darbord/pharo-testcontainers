"
I wait until enough lines of the log of a container hold a text, or match a regular expression.

	container waitFor: (TCWaitForLog line: 'ready to accept connections').
	container waitFor: ((TCWaitForLog line: 'Waiting for connections') times: 2).
	container waitFor: (TCWaitForLog regex: 'started in \d+ ms')
"
Class {
	#name : 'TCWaitForLog',
	#superclass : 'TCWait',
	#instVars : [
		'description',
		'condition',
		'times'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

{ #category : 'instance creation' }
TCWaitForLog class >> line: aString [

	^ self new
		  description: 'a line of its log with the text ' , aString printString condition: [ :line | line includesSubstring: aString ];
		  yourself
]

{ #category : 'instance creation' }
TCWaitForLog class >> regex: aString [

	| matcher |
	matcher := aString asRegex.
	^ self new
		  description: 'a line of its log that matches the regular expression ' , aString printString
		  condition: [ :line | matcher search: line ];
		  yourself
]

{ #category : 'testing' }
TCWaitForLog >> canBeMetWhenStopped [

	^ true
]

{ #category : 'accessing' }
TCWaitForLog >> description [

	^ times = 1
		  ifTrue: [ description ]
		  ifFalse: [ String streamContents: [ :stream | stream << description << ', ' << times asString << ' times' ] ]
]

{ #category : 'initialization' }
TCWaitForLog >> description: aString condition: aBlock [

	description := aString.
	condition := aBlock
]

{ #category : 'initialization' }
TCWaitForLog >> initialize [

	super initialize.
	times := 1
]

{ #category : 'testing' }
TCWaitForLog >> isMetBy: aContainer within: seconds [

	| count |
	count := aContainer log lines count: condition.
	^ count >= times or: [ self notYet: ('there were {1} such lines' format: { count }) ]
]

{ #category : 'accessing' }
TCWaitForLog >> times: anInteger [
	"How many lines are needed, 1 by default. Some services say that they are ready, start again, and say it again."

	times := anInteger
]

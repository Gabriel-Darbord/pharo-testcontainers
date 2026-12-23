"
I wait until a command in a container ends with the exit code 0.

	container waitFor: (TCWaitForCommand command: #( 'redis-cli' 'ping' ))
"
Class {
	#name : 'TCWaitForCommand',
	#superclass : 'TCWait',
	#instVars : [
		'command'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

{ #category : 'instance creation' }
TCWaitForCommand class >> command: aCommand [
	"The command is written as for TCContainer>>#run:."

	^ self new
		  command: aCommand;
		  yourself
]

{ #category : 'initialization' }
TCWaitForCommand >> command: aCommand [

	command := aCommand
]

{ #category : 'accessing' }
TCWaitForCommand >> description [

	^ 'the success of the command ' , command printString
]

{ #category : 'testing' }
TCWaitForCommand >> isMetBy: aContainer within: seconds [
	"Docker refuses to run a command in a container that ended."

	| result |
	result := [ aContainer run: command within: seconds seconds ]
		          on: TCDockerError , TCDockerNotAnswering
		          do: [ :error |
				          ^ self notYet: (error isDockerUnavailable
						             ifTrue: [ 'it did not end' ]
						             ifFalse: [ error messageText ]) ].
	^ result isSuccess or: [
			  self notYet: (String streamContents: [ :stream |
					   stream << 'the exit code was ' << result exitCode asString << ' and the output '
					   << result log contents trimBoth printString ]) ]
]

"
I am a repeated request whose pauses end 20 milliseconds too early. The clock of the virtual machine goes forward in steps on Linux, so a pause can end a moment before the clock says so.

	TCExampleEarlyRequest new
		request: [ 1 hour wait ];
		isAnsweredWithin: 1 by: [ :answer | true ]
"
Class {
	#name : 'TCExampleEarlyRequest',
	#superclass : 'TCRepeatedRequest',
	#category : 'Testcontainers-Tests-Examples',
	#package : 'Testcontainers-Tests',
	#tag : 'Examples'
}

{ #category : 'private' }
TCExampleEarlyRequest >> isSilentFor: seconds [

	^ super isSilentFor: (seconds - 0.02 max: 0)
]

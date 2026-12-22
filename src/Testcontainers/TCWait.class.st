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
		'timeLimit'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

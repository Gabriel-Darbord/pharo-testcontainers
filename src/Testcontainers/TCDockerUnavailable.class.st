"
I am signaled when Docker cannot be used at all. My subclasses say why: TCDockerNotFound and TCDockerNotAnswering.

Inside a test, TCSettings decides whether I fail the test or skip it:

	TCSettings current skipWithoutDocker: true
"
Class {
	#name : 'TCDockerUnavailable',
	#superclass : 'TCError',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

{ #category : 'testing' }
TCDockerUnavailable >> isDockerUnavailable [

	^ true
]

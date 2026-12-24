"
I am the superclass of the tests that run other tests, the examples of this package, to see what SUnit makes of them.
"
Class {
	#name : 'TCSUnitTestCase',
	#superclass : 'TCDockerTestCase',
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'testing' }
TCSUnitTestCase class >> isAbstract [

	^ self == TCSUnitTestCase
]

{ #category : 'helpers' }
TCSUnitTestCase >> messageOf: aTestCase [
	"What the reader of the failure sees."

	^ self outsideOfThisTest: [
			  [
				  aTestCase runCaseManaged.
				  self fail: 'the test had to fail' ]
				  on: TestResult failure , TestResult error
				  do: [ :error | error messageText ] ]
]

{ #category : 'helpers' }
TCSUnitTestCase >> outsideOfThisTest: aBlock [
	"SUnit then makes a new execution environment, as for any run. Answer the value of aBlock."

	| value |
	DefaultExecutionEnvironment beActiveDuring: [ value := aBlock value ].
	^ value
]

{ #category : 'helpers' }
TCSUnitTestCase >> withoutDockerSkipping: aBoolean do: aBlock [

	| session settings |
	session := TCSession new
		           client: (TCDockerClient on: (TCDockerHost url: 'unix:///no/docker.sock' origin: 'a test'));
		           yourself.
	settings := TCSettings new
		            skipWithoutDocker: aBoolean;
		            yourself.
	TCSession use: session during: [ TCSettings use: settings during: aBlock ]
]

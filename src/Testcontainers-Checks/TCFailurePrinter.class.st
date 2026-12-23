"
I print the exception of each test that fails on the standard output. The result of a suite names these tests, but does not keep their exceptions. The script checks/two_at_once.py enables me: I am disabled by default.

	TCFailurePrinter isEnabled: true.
	(TCExampleTest selector: #fails) run
"
Class {
	#name : 'TCFailurePrinter',
	#superclass : 'TestExecutionService',
	#category : 'Testcontainers-Checks',
	#package : 'Testcontainers-Checks'
}

{ #category : 'testing' }
TCFailurePrinter class >> isEnabledByDefault [

	^ false
]

{ #category : 'controlling' }
TCFailurePrinter >> handleException: anException [

	(TestResult failure , TestResult error handles: anException) ifFalse: [ ^ self ].
	Stdio stdout
		nextPutAll: (String streamContents: [ :stream |
						 stream
							 print: executionEnvironment testCase;
							 << ' ended with ';
							 << anException description ]);
		lf;
		flush
]

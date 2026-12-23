"
I test each way of waiting for a container: when it becomes ready, when it does not in time, and when it stops.
"
Class {
	#name : 'TCWaitTest',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-Waiting',
	#package : 'Testcontainers-Tests',
	#tag : 'Waiting'
}

{ #category : 'helpers' }
TCWaitTest >> alpine: aCommand [

	^ (TCContainer image: TCTestImages alpine)
		  command: aCommand;
		  timeLimit: 8 seconds;
		  yourself
]

{ #category : 'helpers' }
TCWaitTest >> should: aBlock raise: anErrorClass saying: strings [

	self
		should: aBlock
		raise: anErrorClass
		withExceptionDo: [ :error |
		strings do: [ :each | self assert: (error messageText includesSubstring: each) description: error messageText ] ]
]

{ #category : 'helpers' }
TCWaitTest >> shouldTimeOutWithin: aDuration container: aContainer [

	| duration |
	duration := [ self should: [ aContainer start ] raise: TCWaitTimedOut ] timeToRun.
	self assert: duration < aDuration
]

{ #category : 'tests' }
TCWaitTest >> testCommand [

	| container |
	container := (self alpine: 'sleep 1; touch /ready; sleep 600')
		             waitFor: (TCWaitForCommand command: #( 'test' '-f' '/ready' ));
		             start.
	self assert: (container run: #( 'ls' '/ready' )) isSuccess
]

{ #category : 'tests' }
TCWaitTest >> testCommandThatDoesNotEnd [

	self
		should: [
				(self alpine: 'sleep 600')
					waitFor: ((TCWaitForCommand command: #( 'sleep' '500' )) timeLimit: 1 second);
					start ]
		raise: TCWaitTimedOut
		saying: #( 'did not end' )
]

{ #category : 'tests' }
TCWaitTest >> testCommandThatGoesOnWriting [
	"Its output does not make the time longer."

	self shouldTimeOutWithin: 3 seconds container: ((self alpine: 'sleep 600') waitFor:
			 ((TCWaitForCommand command: 'for i in 1 2 3 4 5 6 7 8 9 10; do echo $i; sleep 0.5; done') timeLimit: 1 second))
]

{ #category : 'tests' }
TCWaitTest >> testCommandThatNeverSucceeds [
	"The limit leaves a busy machine the time for a whole look."

	| container |
	container := self alpine: 'sleep 600'.
	container waitFor: ((TCWaitForCommand command: 'echo not now; exit 9') timeLimit: 5 seconds).
	self should: [ container start ] raise: TCWaitTimedOut saying: #( 'not now' 'exit code was 9' )
]

{ #category : 'tests' }
TCWaitTest >> testHealthCheck [

	| container |
	container := (self alpine: 'sleep 1; touch /ready; sleep 600')
		             customize: [ :request |
				             request at: 'Healthcheck' put: {
							             ('Test' -> #( 'CMD-SHELL' 'test -f /ready' )).
							             ('Interval' -> 200000000) } asDictionary ];
		             waitFor: TCWaitForHealthCheck new;
		             start.
	self assert: (container run: #( 'ls' '/ready' )) isSuccess
]

{ #category : 'tests' }
TCWaitTest >> testHealthCheckThatTheImageDoesNotHave [

	self
		should: [
				(self alpine: 'sleep 600')
					waitFor: TCWaitForHealthCheck new;
					start ]
		raise: TCError
		saying: #( 'has no health check' )
]

{ #category : 'tests' }
TCWaitTest >> testHttp [

	| container |
	container := (TCContainer image: TCTestImages nginx)
		             copy: 'all green' to: '/usr/share/nginx/html/health.html';
		             waitForHttp: '/health.html' onPort: 80;
		             waitFor: ((TCWaitForHttp path: '/none' port: 80) status: 404);
		             waitFor:
			             ((TCWaitForHttp path: '/health.html' port: 80) condition: [ :response |
					              response contents includesSubstring: 'green' ]);
		             start.
	self assert: container isRunning
]

{ #category : 'tests' }
TCWaitTest >> testHttpAnswerThatComesSlowly [
	"One byte each half second."

	self shouldTimeOutWithin: 5 seconds container: ((self alpine: #( 'nc' '-lk' '-p' '80' '-e' '/answer' ))
			 copy:
				 '#!/bin/sh<l>printf "HTTP/1.0 200 OK\r\nContent-Length: 20\r\n\r\n"<l>for i in $(seq 20); do printf x; sleep 0.5; done<l>'
					 expandMacros
			 to: '/answer'
			 mode: 8r755;
			 waitFor: ((TCWaitForHttp path: '/' port: 80) timeLimit: 2 seconds);
			 yourself)
]

{ #category : 'tests' }
TCWaitTest >> testHttpWithAnotherStatus [

	self
		should: [
				(TCContainer image: TCTestImages nginx)
					timeLimit: 5 seconds;
					waitForHttp: '/none' onPort: 80;
					start ]
		raise: TCWaitTimedOut
		saying: #( 'GET /none' '404' )
]

{ #category : 'tests' }
TCWaitTest >> testImageStaysResponsive [
	"Another process of the same priority goes on while this one starts a container and waits."

	| gaps last ticker |
	gaps := OrderedCollection new.
	last := Time millisecondClockValue.
	ticker := [
		          [
			          5 milliSeconds wait.
			          gaps add: (Time millisecondsSince: last).
			          last := Time millisecondClockValue ] repeat ] fork.
	[
		(self alpine: 'sleep 1; echo ready; sleep 600')
			waitForLog: 'ready';
			start ] ensure: [ ticker terminate ].
	self assert: gaps size > 50.
	self assert: gaps max < 500
]

{ #category : 'tests' }
TCWaitTest >> testLog [

	(self alpine: 'for i in 1 2 3; do echo turn $i; sleep 0.3; done; sleep 600')
		waitFor: ((TCWaitForLog line: 'turn') times: 3);
		waitFor: (TCWaitForLog regex: 'turn [3-9]');
		start
]

{ #category : 'tests' }
TCWaitTest >> testLogOfAContainerThatEnds [
	"What it had to do is done, so it is ready."

	| container |
	container := (self alpine: 'echo all done')
		             waitForLog: 'all done';
		             start.
	self assert: container isStarted
]

{ #category : 'tests' }
TCWaitTest >> testLogThatIsNotWritten [

	self
		should: [
				(self alpine: 'echo turn; sleep 600')
					timeLimit: 5 seconds;
					waitFor: ((TCWaitForLog line: 'turn') times: 2);
					start ]
		raise: TCWaitTimedOut
		saying: #( 'within 5 seconds' '2 times' 'there were 1 such lines' )
]

{ #category : 'tests' }
TCWaitTest >> testLookCutShortKeepsWhatWasSeenBefore [

	self
		should: [
				(self alpine: 'sleep 600')
					waitFor: ((TCWaitForCommand command: 'test -f /again && sleep 500; touch /again; echo not now; exit 9') timeLimit: 5 seconds);
					start ]
		raise: TCWaitTimedOut
		saying: #( 'not now' 'exit code was 9' )
]

{ #category : 'tests' }
TCWaitTest >> testPort [
	"Docker accepts connections before the container does."

	| container |
	container := (self alpine: 'sleep 1; echo listening; nc -lk -p 80 -e cat')
		             exposePort: 80;
		             start.
	self assert: container log output equals: 'listening<l>' expandMacros
]

{ #category : 'tests' }
TCWaitTest >> testPortWithoutListener [

	self
		should: [
				(self alpine: 'sleep 600')
					timeLimit: 1 second;
					exposePort: 80;
					start ]
		raise: TCWaitTimedOut
		saying: #( 'port 80' )
]

{ #category : 'tests' }
TCWaitTest >> testStoppedContainerIsAnErrorAtOnce [
	"For each way of waiting. The time limit is of 8 seconds."

	{
		(TCWaitForPort on: 80).
		(TCWaitForLog line: 'ready').
		(TCWaitForHttp path: '/' port: 80).
		(TCWaitForCommand command: #( 'false' )) } do: [ :wait |
			| duration |
			duration := [
				            self
					            should: [
							            (self alpine: 'echo no luck; sleep 0.5; exit 7')
								            waitFor: wait;
								            start ]
					            raise: TCContainerStopped
					            saying: #( 'exit code 7' 'no luck' ) ] timeToRun.
			self assert: duration < 5 seconds ]
]

{ #category : 'tests' }
TCWaitTest >> testTheTimeLimitOfAConditionWins [

	| duration |
	duration := [
		            self
			            should: [
					            (self alpine: 'sleep 600')
						            waitFor: ((TCWaitForLog line: 'ready') timeLimit: 500 milliSeconds);
						            start ]
			            raise: TCWaitTimedOut ] timeToRun.
	self assert: duration < 5 seconds
]

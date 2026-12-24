"
I test each way of waiting for a container: when it becomes ready, when it does not in time, and when it stops.
"
Class {
	#name : 'TCWaitTest',
	#superclass : 'TCDockerTestCase',
	#category : 'Testcontainers-Tests-Waiting',
	#package : 'Testcontainers-Tests',
	#tag : 'Waiting'
}

{ #category : 'helpers' }
TCWaitTest >> alpine: aCommand [

	^ (TCContainer image: TCTestImages alpine)
		  command: aCommand;
		  timeLimit: 10 minutes;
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
TCWaitTest >> shouldEndEarly: aBlock [
	"What is waited for would take ten minutes. Two of them leave a very busy machine the time to create and remove some containers."

	self assert: aBlock timeToRun < 2 minutes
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
	"Its output does not make the time longer. It would succeed after ten minutes."

	| container |
	container := (self alpine: 'sleep 600') waitFor:
		             ((TCWaitForCommand command: 'for i in $(seq 1200); do echo $i; sleep 0.5; done') timeLimit: 1 second).
	self shouldEndEarly: [ self should: [ container start ] raise: TCWaitTimedOut ]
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
TCWaitTest >> testConditionOfTheUser [
	"The example of docs/waiting.md."

	| container |
	container := (self alpine: 'sleep 1; touch /ready; sleep 600')
		             waitFor: (TCExampleWaitForFile new path: '/ready');
		             start.
	self assert: (container run: #( 'ls' '/ready' )) isSuccess
]

{ #category : 'tests' }
TCWaitTest >> testConditionOfTheUserInAContainerThatStops [
	"Docker refuses a command in a container that stopped, or that stops at this moment. The condition does not have to know that."

	#( 'echo no luck; exit 7' 'sleep 0.5; echo no luck; exit 7' 'sleep 1; echo no luck; exit 7' ) do: [ :command |
			self shouldEndEarly: [
					self
						should: [
								(self alpine: command)
									waitFor: (TCExampleWaitForFile new path: '/ready');
									start ]
						raise: TCContainerStopped
						saying: #( 'exit code 7' 'no luck' ) ] ]
]

{ #category : 'tests' }
TCWaitTest >> testContainerThatStopsDuringALook [
	"A look may never end when the container stops at that moment, or may end with a success that came too late. Here the condition does that. The state of the container has the last word, also at the end of the time limit. The limit of the second case leaves a busy Docker the time to end the container."

	{
		([ :response | 1 hour wait ] -> 10 minutes).
		([ :response | 1 hour wait ] -> 10 seconds).
		([ :response |
			 3 seconds wait.
			 true ] -> 10 minutes) } do: [ :each |
			self shouldEndEarly: [
					self
						should: [
								(TCContainer image: TCTestImages nginx)
									command: 'nginx; sleep 1; echo no luck; exit 7';
									timeLimit: each value;
									waitFor: ((TCWaitForHttp path: '/' port: 80) condition: each key);
									start ]
						raise: TCContainerStopped
						saying: #( 'exit code 7' 'no luck' ) ] ]
]

{ #category : 'tests' }
TCWaitTest >> testErrorInALook [
	"It goes to the user, unless the container stopped: then that is the reason."

	self
		should: [
				(self alpine: 'sleep 600')
					waitFor: (TCExampleWaitForBlock new block: [ :container | self error: 'the client broke' ]);
					start ]
		raise: Error
		whoseDescriptionIncludes: 'the client broke'
		description: 'the error of the condition'.
	self
		should: [
				(self alpine: 'echo no luck; exit 7')
					waitFor: (TCExampleWaitForBlock new block: [ :container |
									 [ container isRunning ] whileTrue.
									 self error: 'the client broke' ]);
					start ]
		raise: TCContainerStopped
		saying: #( 'exit code 7' 'no luck' )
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
	"One byte each half second. The answer would be complete after ten minutes. The status is there at once, but this condition asks for the whole answer."

	| container |
	container := (self alpine: #( 'nc' '-lk' '-p' '80' '-e' '/answer' ))
		             copy:
			             '#!/bin/sh<l>printf "HTTP/1.0 200 OK\r\nContent-Length: 1200\r\n\r\n"<l>for i in $(seq 1200); do printf x; sleep 0.5; done<l>'
				             expandMacros
		             to: '/answer'
		             mode: 8r755;
		             waitForHttp: '/' onPort: 80;
		             waitFor: ((TCWaitForHttp path: '/' port: 80)
				              condition: [ :response | response contents size = 1200 ];
				              timeLimit: 2 seconds);
		             yourself.
	self shouldEndEarly: [ self should: [ container start ] raise: TCWaitTimedOut ]
]

{ #category : 'tests' }
TCWaitTest >> testHttpAnswerThatIsCut [
	"The service closes the connection in the middle of its first three answers: one with a length, one in chunks and one that is compressed. The condition only gets the whole answer that comes then."

	| container bodies |
	bodies := OrderedCollection new.
	container := (self alpine: #( 'nc' '-lk' '-p' '80' '-e' '/answer' ))
		             copy:
			             '#!/bin/sh<l>while read -r line && [ ${#line} -gt 1 ]; do :; done<l>echo >> /count<l>printf "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n"<l>case $(cat /count | wc -l) in<l>1) printf "Content-Length: 18\r\n\r\n{\"status\"" ;;<l>2) printf "Transfer-Encoding: chunked\r\n\r\n12\r\n{\"status\"" ;;<l>3) printf "Content-Encoding: gzip\r\nContent-Length: 38\r\n\r\n"; printf "{\"status\":\"ready\"}" | gzip | head -c 20 ;;<l>*) printf "Content-Length: 18\r\n\r\n{\"status\":\"ready\"}" ;;<l>esac<l>'
				             expandMacros
		             to: '/answer'
		             mode: 8r755;
		             waitFor: ((TCWaitForHttp path: '/' port: 80) condition: [ :response |
						              bodies add: response contents.
						              response contents includesSubstring: 'ready' ]);
		             start.
	self assert: bodies asArray equals: #( '{"status":"ready"}' ).
	self assert: (container run: 'cat /count | wc -l') output trimBoth equals: '4'
]

{ #category : 'tests' }
TCWaitTest >> testHttpAnswerThatIsNoText [
	"A status needs no body. A condition gets the body, also when it is not in the encoding that is expected."

	| container bodies |
	bodies := OrderedCollection new.
	container := (TCContainer image: TCTestImages nginx)
		             copy: #[ 99 97 102 233 10 ] to: '/usr/share/nginx/html/index.html';
		             copy: #[ 99 97 102 233 10 ] to: '/usr/share/nginx/html/bytes.bin';
		             copy: 'café' to: '/usr/share/nginx/html/text.html';
		             copy: '' to: '/usr/share/nginx/html/empty.html';
		             waitForHttp: '/' onPort: 80;
		             yourself.
	#( '/' '/bytes.bin' '/text.html' '/empty.html' ) do: [ :path |
			container waitFor: ((TCWaitForHttp path: path port: 80) condition: [ :response |
						 bodies add: response contents.
						 response isSuccess ]) ].
	container start.
	self assert: bodies asArray equals: {
			('café' copyWith: Character lf).
			#[ 99 97 102 233 10 ].
			'café'.
			'' }
]

{ #category : 'tests' }
TCWaitTest >> testHttpAnswerWithoutBody [
	"The connection stays open after it, so nothing tells a condition that no body comes, except the status."

	| bodies |
	bodies := OrderedCollection new.
	self shouldEndEarly: [
			| container |
			container := (TCContainer image: TCTestImages nginx)
				             copy: 'server { listen 80; location /empty { return 204; } location /same { return 304; } }'
				             to: '/etc/nginx/conf.d/default.conf';
				             timeLimit: 10 minutes;
				             yourself.
			#( '/empty' 204 '/same' 304 ) pairsDo: [ :path :status |
					container waitFor: ((TCWaitForHttp path: path port: 80) condition: [ :response |
								 bodies add: response contents.
								 response code = status ]) ].
			container start ].
	self assert: bodies asArray equals: #( '' '' )
]

{ #category : 'tests' }
TCWaitTest >> testHttpInAConditionOfTheUser [
	"One of two addresses is enough. The example of docs/waiting.md."

	| container |
	container := (TCContainer image: TCTestImages nginx)
		             exposePort: 80;
		             waitFor: (TCExampleWaitForBlock new block: [ :started |
					              #( '/none' '/' ) anySatisfy: [ :path | (TCWaitForHttp path: path port: 80) isMetBy: started within: 5 ] ]);
		             start.
	self assert: container isRunning
]

{ #category : 'tests' }
TCWaitTest >> testHttpServiceThatNeverAnswersItsFirstRequest [
	"One lost request does not cost the whole time limit. The next answers need seven seconds, which is more than the first request got."

	self shouldEndEarly: [
			(self alpine: #( 'nc' '-lk' '-p' '80' '-e' '/answer' ))
				copy:
					'#!/bin/sh<l>while read -r line && [ ${#line} -gt 1 ]; do :; done<l>echo >> /count<l>[ $(cat /count | wc -l) = 1 ] && sleep 600<l>sleep 7<l>printf "HTTP/1.0 200 OK\r\nContent-Length: 0\r\n\r\n"<l>'
						expandMacros
				to: '/answer'
				mode: 8r755;
				waitForHttp: '/' onPort: 80;
				start ]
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
TCWaitTest >> testLargeHttpAnswer [
	"Zinc does not read more than 16 MB by itself."

	| size |
	size := 0.
	(TCContainer image: TCTestImages nginx)
		command: 'head -c 20000000 /dev/zero > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"';
		waitForHttp: '/' onPort: 80;
		waitFor: ((TCWaitForHttp path: '/' port: 80) condition: [ :response |
						 size := response contents size.
						 response isSuccess ]);
		start.
	self assert: size equals: 20000000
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
TCWaitTest >> testPortWithoutListenerWhenDockerIsSlow [
	"In the second container, a service listens where only the container itself can reach it. Some images do that while they prepare a database. The limit leaves a busy machine the time for a whole look."

	#( 'sleep 600' 'nc -lk -s 127.0.0.1 -p 80 -e cat' ) do: [ :command |
			self
				should: [
						(self alpine: command)
							waitFor: ((TCExampleWaitForPort on: 80) timeLimit: 5 seconds);
							start ]
				raise: TCWaitTimedOut
				saying: #( 'port 80' 'nothing in the container listens' ) ]
]

{ #category : 'tests' }
TCWaitTest >> testPortWrittenWithItsProtocol [

	| container |
	container := (self alpine: 'nc -lk -p 80 -e cat')
		             waitFor: (TCWaitForPort on: '80/tcp');
		             start.
	self assert: (container portFor: 80) isInteger
]

{ #category : 'tests' }
TCWaitTest >> testStoppedContainerIsAnErrorAtOnce [
	"For each way of waiting. The time limit is of ten minutes."

	{
		(TCWaitForPort on: 80).
		(TCWaitForLog line: 'ready').
		(TCWaitForHttp path: '/' port: 80).
		(TCWaitForCommand command: #( 'false' )) } do: [ :wait |
			self shouldEndEarly: [
					self
						should: [
								(self alpine: 'echo no luck; sleep 0.5; exit 7')
									waitFor: wait;
									start ]
						raise: TCContainerStopped
						saying: #( 'exit code 7' 'no luck' ) ] ]
]

{ #category : 'tests' }
TCWaitTest >> testStoppedContainerWhenDockerIsSlow [
	"Docker says how the container is a second after the time limit. That still is what the user has to know."

	| container |
	container := (TCExampleSlowContainer image: TCTestImages alpine)
		             command: 'echo no luck; exit 7';
		             waitForLog: 'no luck';
		             start.
	self
		should: [ ((TCWaitForLog line: 'never') timeLimit: 1 second) waitUntilReady: container ]
		raise: TCContainerStopped
		saying: #( 'exit code 7' 'no luck' )
]

{ #category : 'tests' }
TCWaitTest >> testTheTimeLimitOfAConditionWins [

	self shouldEndEarly: [
			self
				should: [
						(self alpine: 'sleep 600')
							waitFor: ((TCWaitForLog line: 'ready') timeLimit: 500 milliSeconds);
							start ]
				raise: TCWaitTimedOut ]
]

{ #category : 'tests' }
TCWaitTest >> testTimeLimitWhenDockerIsSlow [
	"Docker needs longer than the time limit to say how the container is. The log is there at once, so it is what counts."

	| container |
	container := (TCExampleSlowContainer image: TCTestImages alpine)
		             command: 'echo ready; sleep 600';
		             waitForLog: 'ready';
		             start.
	container delay: 20 seconds.
	((TCWaitForLog line: 'ready') timeLimit: 10 seconds) waitUntilReady: container.
	self shouldEndEarly: [
		self should: [ ((TCWaitForLog line: 'never') timeLimit: 1 second) waitUntilReady: container ] raise: TCWaitTimedOut ]
]

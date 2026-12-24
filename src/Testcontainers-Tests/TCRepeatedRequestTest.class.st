"
I test when TCRepeatedRequest sends a request again, and which answer it takes. The requests are blocks, so no service is needed. The time limits are much longer than what is waited for, because a busy machine is slow.
"
Class {
	#name : 'TCRepeatedRequestTest',
	#superclass : 'TestCase',
	#instVars : [
		'count'
	],
	#category : 'Testcontainers-Tests-Waiting',
	#package : 'Testcontainers-Tests',
	#tag : 'Waiting'
}

{ #category : 'helpers' }
TCRepeatedRequestTest >> request: aBlock [
	"aBlock receives the number of the request, from 1."

	^ TCRepeatedRequest new
		  patience: 0.1;
		  request: [
				  count := count + 1.
				  aBlock value: count ];
		  yourself
]

{ #category : 'running' }
TCRepeatedRequestTest >> setUp [

	super setUp.
	count := 0
]

{ #category : 'tests' }
TCRepeatedRequestTest >> testAnswerAtOnce [

	self assert: ((self request: [ :number | number ])
			 patience: 60;
			 isAnsweredWithin: 60 by: [ :answer | answer = 1 ]).
	self assert: count equals: 1
]

{ #category : 'tests' }
TCRepeatedRequestTest >> testEachAnswerIsSlow [
	"Each answer needs two seconds, and the pauses are over long before. The first request is still open then, so its answer is the one that counts."

	| answers |
	answers := OrderedCollection new.
	self assert: ((self request: [ :number |
				  2 seconds wait.
				  number ]) isAnsweredWithin: 60 by: [ :answer |
				 answers add: answer.
				 true ]).
	self assert: answers asArray equals: #( 1 ).
	self assert: count > 1
]

{ #category : 'tests' }
TCRepeatedRequestTest >> testErrorOfWhoAccepts [
	"It is no failure of the request, so it reaches the sender. No request goes on."

	| ended |
	ended := false.
	self
		should: [
				(self request: [ :number |
						 number = 1 ifTrue: [ [ 1 hour wait ] ensure: [ ended := true ] ].
						 number ]) isAnsweredWithin: 60 by: [ :answer | self error: 'on purpose' ] ]
		raise: Error
		whoseDescriptionIncludes: 'on purpose'
		description: 'the error of the block'.
	self assert: ended
]

{ #category : 'tests' }
TCRepeatedRequestTest >> testFirstRequestIsLost [

	self assert: ((self request: [ :number |
				  number = 1 ifTrue: [ 1 hour wait ].
				  number ]) isAnsweredWithin: 60 by: [ :answer | answer = 2 ])
]

{ #category : 'tests' }
TCRepeatedRequestTest >> testFirstRequestIsSlowAndTheOthersAreRefused [
	"With an answer that is not the right one, or without any."

	#( 'busy' nil ) do: [ :refusal |
			count := 0.
			self assert: ((self request: [ :number |
						  number = 1
							  ifTrue: [
									  1 second wait.
									  'ready' ]
							  ifFalse: [ refusal ] ]) isAnsweredWithin: 60 by: [ :answer | answer = 'ready' ]) ]
]

{ #category : 'tests' }
TCRepeatedRequestTest >> testNoRequestWhenTheTimeIsNearlyOver [
	"The only pause ends a moment before the time limit. Another request would have no time for an answer."

	self deny: (TCExampleEarlyRequest new
			 request: [
					 count := count + 1.
					 1 hour wait ];
			 isAnsweredWithin: 1 by: [ :answer | true ]).
	self assert: count equals: 1
]

{ #category : 'tests' }
TCRepeatedRequestTest >> testNoRightAnswer [
	"No other request is open, so there is nothing more to wait for."

	#( 'busy' nil ) do: [ :refusal |
			count := 0.
			self deny: ((self request: [ :number | refusal ])
					 patience: 60;
					 isAnsweredWithin: 60 by: [ :answer | answer = 'ready' ]).
			self assert: count equals: 1 ]
]

{ #category : 'tests' }
TCRepeatedRequestTest >> testSilence [
	"The pauses get longer, and no request goes on when the time is over."

	| silences ended |
	silences := OrderedCollection new.
	ended := 0.
	self deny: ((self request: [ :number | [ 1 hour wait ] ensure: [ ended := ended + 1 ] ])
			 onSilence: [ :seconds | silences add: seconds ];
			 isAnsweredWithin: 2 by: [ :answer | true ]).
	self assert: (count between: 2 and: 5).
	self assert: silences size equals: count.
	self assert: silences last >= 2.
	self assert: ended equals: count
]

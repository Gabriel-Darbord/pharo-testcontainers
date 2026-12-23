"
I test that each service can be used as soon as it is started, with the address it gives. The client is the one in its container, or a few bytes on its port: no client library is needed to run me.
"
Class {
	#name : 'TCServiceTest',
	#superclass : 'TCDockerTestCase',
	#category : 'Testcontainers-Tests-Services',
	#package : 'Testcontainers-Tests',
	#tag : 'Services'
}

{ #category : 'helpers' }
TCServiceTest >> answerTo: bytes on: aService [
	"What the service sends back first on a new connection."

	| stream |
	stream := ZdcSocketStream openConnectionToHostNamed: aService host port: aService port.
	^ [
		  stream
			  nextPutAll: bytes;
			  flush.
		  (stream upTo: Character lf asInteger) asString trimRight ] ensure: [ stream close ]
]

{ #category : 'helpers' }
TCServiceTest >> firstByteAfter: bytes on: aService [

	| stream |
	stream := ZdcSocketStream openConnectionToHostNamed: aService host port: aService port.
	^ [
		  stream
			  nextPutAll: bytes;
			  flush.
		  stream next asCharacter ] ensure: [ stream close ]
]

{ #category : 'tests' }
TCServiceTest >> testMongoDB [

	| mongo |
	mongo := TCMongoDB new start.
	self assert: mongo url equals: 'mongodb://127.0.0.1:' , mongo port asString.
	self
		assert: (mongo run: #( 'mongosh' '--quiet' '--eval' 'db.items.insertOne({ a: 1 }); db.items.countDocuments()' )) output trimBoth
		equals: '1'
]

{ #category : 'tests' }
TCServiceTest >> testMongoDBWithUser [

	| mongo inside |
	mongo := TCMongoDB new
		         user: 'admin' password: 'se:cret';
		         start.
	self assert: mongo url equals: 'mongodb://admin:se%3Acret@127.0.0.1:' , mongo port asString.
	inside := mongo url copyReplaceAll: mongo port asString with: '27017'.
	self
		assert: (mongo run: {
					 'mongosh'.
					 inside.
					 '--quiet'.
					 '--eval'.
					 'db.adminCommand({ listDatabases: 1 }).ok' }) output trimBoth
		equals: '1'.
	self deny: (mongo run: #( 'mongosh' '--quiet' '--eval' 'db.adminCommand({ listDatabases: 1 }).ok' )) isSuccess
]

{ #category : 'tests' }
TCServiceTest >> testOpenTelemetryCollector [

	| collector client |
	collector := TCOpenTelemetryCollector new start.
	self assert: collector grpcEndpoint equals: 'http://127.0.0.1:' , (collector portFor: 4317) asString.
	client := ZnClient new
		          url: collector httpEndpoint , '/v1/traces';
		          entity: (ZnEntity
				           with:
					           '{"resourceSpans":[{"scopeSpans":[{"spans":[{"traceId":"5b8efff798038103d269b633813fc60c","spanId":"eee19b7ec3c1b174","name":"a span from Pharo","kind":1}]}]}]}'
				           type: ZnMimeType applicationJson);
		          post;
		          yourself.
	self assert: client response isSuccess.
	collector waitFor: (TCWaitForLog line: 'a span from Pharo').
	collector waitUntilReady
]

{ #category : 'tests' }
TCServiceTest >> testOpenTelemetryCollectorWithAWrongConfiguration [
	"The error shows what the collector says about it."

	self
		should: [
				TCOpenTelemetryCollector new
					configuration: 'receivers: { nothing: }';
					start ]
		raise: TCContainerStopped
		whoseDescriptionIncludes: 'nothing'
		description: 'the log of the collector'
]

{ #category : 'tests' }
TCServiceTest >> testPostgreSQL [

	| postgres result |
	postgres := TCPostgreSQL new
		            user: 'someone';
		            password: 'a/b c';
		            database: 'shop';
		            copy: 'CREATE TABLE customer (name text); INSERT INTO customer VALUES (''Ada'');'
		            to: '/docker-entrypoint-initdb.d/1.sql';
		            start.
	self assert: postgres url equals: ('postgresql://someone:a%2Fb%20c@127.0.0.1:{1}/shop' format: { postgres port }).
	result := postgres run: {
			          'psql'.
			          (postgres url copyReplaceAll: postgres port asString with: '5432').
			          '-tAc'.
			          'SELECT name FROM customer' }.
	self assert: result output trimBoth equals: 'Ada'.
	"The answer to a request for encryption is one byte: N for no."
	self assert: (self firstByteAfter: #[ 0 0 0 8 4 210 22 47 ] on: postgres) equals: $N
]

{ #category : 'tests' }
TCServiceTest >> testRabbitMQ [
	"The server answers a client that speaks no AMQP with the version it speaks."

	| rabbit |
	rabbit := TCRabbitMQ new
		          user: 'someone' password: 'secret';
		          start.
	self assert: rabbit url equals: 'amqp://someone:secret@127.0.0.1:' , rabbit port asString.
	self assert: (self firstByteAfter: 'HELO0000' asByteArray on: rabbit) equals: $A.
	self assert: (rabbit run: #( 'rabbitmqctl' 'authenticate_user' 'someone' 'secret' )) isSuccess
]

{ #category : 'tests' }
TCServiceTest >> testRedis [

	| redis |
	redis := TCRedis new start.
	self assert: redis url equals: 'redis://127.0.0.1:' , redis port asString.
	self assert: (self answerTo: 'PING<r><l>' expandMacros asByteArray on: redis) equals: '+PONG'
]

{ #category : 'tests' }
TCServiceTest >> testServiceNeedsTwoMethods [

	| service |
	service := TCExampleService new start.
	self assert: (ZnClient new
			 url: 'http://' , (service addressFor: 80);
			 get;
			 response) isSuccess
]

{ #category : 'tests' }
TCServiceTest >> testServiceOfAnotherVersion [

	self assert: (TCRedis image: 'redis:7.4.1') image equals: 'redis:7.4.1'
]

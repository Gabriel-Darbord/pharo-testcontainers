"
I test how TCHttpBody reads whole bodies, and sees that the end of one is missing. A stream in memory is the connection: its end is the moment when the other side closes it.
"
Class {
	#name : 'TCHttpBodyTest',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-Docker',
	#package : 'Testcontainers-Tests',
	#tag : 'Docker'
}

{ #category : 'helpers' }
TCHttpBodyTest >> bodyOf: aString [

	^ self bodyOf: aString status: '200 OK'
]

{ #category : 'helpers' }
TCHttpBodyTest >> bodyOf: aString status: aStatus [

	| answer stream |
	answer := String streamContents: [ :out | out << 'HTTP/1.1 ' << aStatus << '<r><n>' << aString ].
	stream := answer expandMacros asByteArray readStream.
	^ (TCHttpBody of: (ZnResponse readHeaderFrom: stream) on: stream) bytes asString
]

{ #category : 'tests' }
TCHttpBodyTest >> testAnswerWithoutBody [
	"Whatever the header says, what comes next is not its body."

	#( '100 Continue' '204 No Content' '304 Not Modified' ) do: [ :status |
			#( 'Server: test<r><n><r><n>more' 'Content-Length: 50<r><n><r><n>more' 'Transfer-Encoding: chunked<r><n><r><n>more' ) do: [
				:each | self assert: (self bodyOf: each status: status) equals: '' ] ]
]

{ #category : 'tests' }
TCHttpBodyTest >> testChunkWithoutSize [

	self should: [ self bodyOf: 'Transfer-Encoding: chunked<r><n><r><n>hello<r><n>' ] raise: ZnParseError
]

{ #category : 'tests' }
TCHttpBodyTest >> testCutBody [
	"The end is missing after the header, in the bytes, in a chunk, between two chunks and in the size of a chunk."

	#( 'Content-Length: 50<r><n><r><n>' 'Content-Length: 50<r><n><r><n>hello' 'Transfer-Encoding: chunked<r><n><r><n>'
	   'Transfer-Encoding: chunked<r><n><r><n>9<r><n>hello' 'Transfer-Encoding: chunked<r><n><r><n>5<r><n>hello<r><n>'
	   'Transfer-Encoding: chunked<r><n><r><n>5<r><n>hello<r><n>1' 'Transfer-Encoding: chunked<r><n><r><n>5<r><n>hello<r><n>0' ) do: [
		:each | self should: [ self bodyOf: each ] raise: ConnectionClosed ]
]

{ #category : 'tests' }
TCHttpBodyTest >> testWholeBody [
	"What comes after the end is not read."

	{
		('Content-Length: 5<r><n><r><n>hello, more' -> 'hello').
		('Content-Length: 0<r><n><r><n>more' -> '').
		('Transfer-Encoding: chunked<r><n><r><n>5<r><n>hello<r><n>B;name=value<r><n>, everybody<r><n>0<r><n><r><n>more'
		 -> 'hello, everybody').
		('Transfer-Encoding: chunked<r><n><r><n>0<r><n><r><n>' -> '').
		('Connection: close<r><n><r><n>hello' -> 'hello') } do: [ :each | self assert: (self bodyOf: each key) equals: each value ]
]

"
I read the body of an HTTP response whose header was read before. I answer its bytes, whatever their type and their number, or signal ConnectionClosed when the connection ends before the body does. Zinc answers what came until then in some of these cases, and refuses a large body.

Some answers have no body, whatever their header says, such as 204 No Content. Without a length and without chunks, the end of the connection is the end of the body. Nothing then tells whether something is missing. I do not decompress.

	response := ZnResponse readHeaderFrom: stream.
	(TCHttpBody of: response on: stream) bytes
"
Class {
	#name : 'TCHttpBody',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'response'
	],
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'instance creation' }
TCHttpBody class >> of: aResponse on: aStream [
	"aStream is binary, and is just after the header of aResponse."

	^ self new
		  setResponse: aResponse stream: aStream;
		  yourself
]

{ #category : 'accessing' }
TCHttpBody >> bytes [

	self isNeverSent ifTrue: [ ^ #[  ] ].
	self isChunked ifTrue: [ ^ self chunks ].
	^ response headers hasContentLength
		  ifTrue: [ self next: response headers contentLength ]
		  ifFalse: [ stream upToEnd ]
]

{ #category : 'private' }
TCHttpBody >> chunks [
	"Each chunk is a line with its size, its bytes and the end of a line. The last chunk has no bytes. The end of its line is read as well, because a size that is cut can be 0 too."

	^ ByteArray streamContents: [ :bytes |
			  | size |
			  [
				  size := self nextChunkSize.
				  bytes nextPutAll: (self next: size).
				  self next: 2.
				  size > 0 ] whileTrue ]
]

{ #category : 'testing' }
TCHttpBody >> isChunked [

	^ (response headers at: 'Transfer-Encoding' ifAbsent: [ '' ]) asString asLowercase includesSubstring: 'chunked'
]

{ #category : 'testing' }
TCHttpBody >> isNeverSent [
	"An answer with one of these statuses ends with its header. A connection that stays open would keep a reader waiting. The header can still give a length: the one that the body of another answer would have."

	^ response isInformational or: [ response isNoContent or: [ response isNotModified ] ]
]

{ #category : 'private' }
TCHttpBody >> next: anInteger [
	"To read no byte from a socket closes it on macOS."

	| bytes |
	anInteger = 0 ifTrue: [ ^ #[  ] ].
	bytes := stream next: anInteger.
	bytes size < anInteger ifTrue: [ self signalClosed ].
	^ bytes
]

{ #category : 'private' }
TCHttpBody >> nextChunkSize [
	"After a semicolon, a server can say more about the chunk. The line is empty when the connection was closed."

	| line |
	line := (ZnLineReader on: stream) nextLine.
	line ifEmpty: [ self signalClosed ].
	^ [ Integer readFrom: (line copyUpTo: $;) trimBoth base: 16 ]
		  on: Error
		  do: [ ZnParseError signal: 'Illegal size of an HTTP chunk' ]
]

{ #category : 'initialization' }
TCHttpBody >> setResponse: aResponse stream: aStream [

	response := aResponse.
	stream := aStream
]

{ #category : 'private' }
TCHttpBody >> signalClosed [

	^ ConnectionClosed signal: 'The connection was closed before the end of the HTTP body'
]

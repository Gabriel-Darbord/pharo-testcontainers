"
I write and read the tar archives in which Docker takes and gives files.

	| archive |
	archive := TCArchive new.
	archive add: 'hello' asByteArray at: '/tmp/hello.txt' mode: 8r644.
	TCArchive contentsOfFileIn: archive contents
"
Class {
	#name : 'TCArchive',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'reading' }
TCArchive class >> contentsOfFileIn: aByteArray [
	"Answer the bytes of the file that was asked for, or nil when it is something else, such as a directory with files in it. Docker puts what was asked for first. The entries before it only carry more details about it."

	| input |
	input := aByteArray readStream.
	[ input atEnd ] whileFalse: [
			| header size bytes type |
			header := input next: 512.
			header first = 0 ifTrue: [ ^ nil ].
			size := self sizeIn: header.
			bytes := input next: size.
			type := header at: 157.
			('0' asByteArray , #[ 0 ] includes: type) ifTrue: [ ^ bytes ].
			('xgLK' asByteArray includes: type) ifFalse: [ ^ nil ].
			input skip: size negated \\ 512 ].
	^ nil
]

{ #category : 'reading' }
TCArchive class >> sizeIn: aHeader [

	| digits |
	digits := (aHeader copyFrom: 125 to: 136) asString select: [ :each | each isDigit ].
	^ Integer readFrom: digits base: 8
]

{ #category : 'adding' }
TCArchive >> add: aByteArray at: aPath mode: anInteger [

	self
		add: aByteArray
		at: aPath
		type: $0
		mode: anInteger
]

{ #category : 'private' }
TCArchive >> add: aByteArray at: aPath type: aCharacter mode: anInteger [
	"A header has room for a path of 100 bytes. A longer path comes before it, as the content of an entry of its own."

	| path |
	path := (aPath withoutPrefix: '/') utf8Encoded.
	path size > 100 ifTrue: [
			self
				addEntry: '././@LongLink' asByteArray
				type: $L
				mode: 0
				contents: (path copyWith: 0) ].
	self
		addEntry: (path first: (path size min: 100))
		type: aCharacter
		mode: anInteger
		contents: aByteArray
]

{ #category : 'adding' }
TCArchive >> addDirectoryAt: aPath mode: anInteger [
	"A directory needs an entry only when it is empty or has a mode of its own. Docker makes the others for the files in them."

	self
		add: #[  ]
		at: aPath
		type: $5
		mode: anInteger
]

{ #category : 'private' }
TCArchive >> addEntry: aName type: aCharacter mode: anInteger contents: aByteArray [

	stream
		nextPutAll: (self
				 headerOf: aName
				 type: aCharacter
				 mode: anInteger
				 size: aByteArray size);
		nextPutAll: aByteArray;
		nextPutAll: (ByteArray new: aByteArray size negated \\ 512)
]

{ #category : 'accessing' }
TCArchive >> contents [
	"An archive ends with two empty blocks."

	^ stream contents , (ByteArray new: 1024)
]

{ #category : 'private' }
TCArchive >> headerOf: aName type: aCharacter mode: anInteger size: aSize [
	"The checksum is the sum of the bytes of the header, with spaces where it goes itself."

	| header |
	header := ByteArray new: 512.
	self
		put: aName at: 1 in: header;
		put: (self octal: anInteger digits: 7) at: 101 in: header;
		put: (self octal: 0 digits: 7) at: 109 in: header;
		put: (self octal: 0 digits: 7) at: 117 in: header;
		put: (self octal: aSize digits: 11) at: 125 in: header;
		put: (self octal: DateAndTime now asUnixTime digits: 11) at: 137 in: header;
		put: (String new: 8 withAll: Character space) asByteArray at: 149 in: header;
		put: { aCharacter asInteger } asByteArray at: 157 in: header;
		put: 'ustar' asByteArray at: 258 in: header;
		put: '00' asByteArray at: 264 in: header;
		put: (self octal: header sum digits: 6) at: 149 in: header;
		put: #[ 0 ] at: 155 in: header.
	^ header
]

{ #category : 'initialization' }
TCArchive >> initialize [

	super initialize.
	stream := WriteStream on: #[  ]
]

{ #category : 'private' }
TCArchive >> octal: anInteger digits: aNumber [

	^ (anInteger printStringBase: 8 length: aNumber padded: true) asByteArray
]

{ #category : 'private' }
TCArchive >> put: bytes at: anIndex in: aHeader [

	aHeader
		replaceFrom: anIndex
		to: anIndex + bytes size - 1
		with: bytes
		startingAt: 1
]

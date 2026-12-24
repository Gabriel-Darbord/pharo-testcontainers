"
I am what a container, or a command in it, wrote. Docker sends the standard output and the standard error in one stream of blocks, each with a header. I keep the two apart, and also together in the order they were written.

	(container log) output.
	(container log) errorOutput.
	(container log) contents
"
Class {
	#name : 'TCOutput',
	#superclass : 'Object',
	#instVars : [
		'all',
		'output',
		'errorOutput'
	],
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'instance creation' }
TCOutput class >> multiplexed: aByteArray [
	"Each block starts with eight bytes: 1 for the output or 2 for the errors, three zeros, and the size of the block."

	| input all output errorOutput |
	input := aByteArray readStream.
	all := WriteStream on: #[  ].
	output := WriteStream on: #[  ].
	errorOutput := WriteStream on: #[  ].
	[ input atEnd ] whileFalse: [
			| header bytes |
			header := input next: 8.
			bytes := input next: (header unsignedLongAt: 5 bigEndian: true).
			all nextPutAll: bytes.
			(header first = 2
				 ifTrue: [ errorOutput ]
				 ifFalse: [ output ]) nextPutAll: bytes ].
	^ self new setAll: all contents output: output contents errorOutput: errorOutput contents
]

{ #category : 'instance creation' }
TCOutput class >> plain: aByteArray [
	"A container with a terminal writes everything in one stream."

	^ self new setAll: aByteArray output: aByteArray errorOutput: #[  ]
]

{ #category : 'accessing' }
TCOutput >> contents [
	"Both outputs, in the order Docker received them."

	^ all
]

{ #category : 'private' }
TCOutput >> decode: aByteArray [
	"A container may write anything. What is not UTF-8 becomes the character that stands for the unknown."

	^ [ aByteArray utf8Decoded ]
		  on: ZnInvalidUTF8 , ZnIncomplete
		  do: [ :error | error resume: 16rFFFD ]
]

{ #category : 'accessing' }
TCOutput >> errorOutput [

	^ errorOutput
]

{ #category : 'accessing' }
TCOutput >> lines [

	^ all lines
]

{ #category : 'accessing' }
TCOutput >> output [

	^ output
]

{ #category : 'printing' }
TCOutput >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: (all contractTo: 60);
		nextPut: $)
]

{ #category : 'initialization' }
TCOutput >> setAll: allBytes output: outputBytes errorOutput: errorBytes [

	all := self decode: allBytes.
	output := self decode: outputBytes.
	errorOutput := self decode: errorBytes
]

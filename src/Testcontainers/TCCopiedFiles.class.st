"
I am the files and directories that are put in a container before it starts. Each has a path in the container, and a mode as the one of chmod. A second file for the same path replaces the first.

	TCCopiedFiles new
		add: 'hello' asByteArray to: '/tmp/hello.txt' mode: 8r644;
		addFile: FileLocator home / 'configuration' to: '/etc/mine';
		archive
"
Class {
	#name : 'TCCopiedFiles',
	#superclass : 'Object',
	#instVars : [
		'entries'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

{ #category : 'adding' }
TCCopiedFiles >> add: aByteArray to: aPath mode: anInteger [

	entries at: aPath put: [ :archive | archive add: aByteArray at: aPath mode: anInteger ]
]

{ #category : 'adding' }
TCCopiedFiles >> addDirectoryTo: aPath mode: anInteger [

	entries at: aPath put: [ :archive | archive addDirectoryAt: aPath mode: anInteger ]
]

{ #category : 'adding' }
TCCopiedFiles >> addFile: aFileReference to: aPath [
	"A file, or a directory with all that is in it. The files and the directories inside keep their modes. The container may already have a directory at aPath, such as /tmp, so that one keeps the mode it has there."

	aFileReference isDirectory ifFalse: [ ^ self addOne: aFileReference to: aPath ].
	aFileReference hasChildren ifFalse: [ ^ self addDirectoryTo: aPath mode: 8r755 ].
	aFileReference allChildren allButFirst do: [ :each |
		self addOne: each to: ('/' join: { aPath } , (each relativeTo: aFileReference) segments) ]
]

{ #category : 'private' }
TCCopiedFiles >> addOne: aFileReference to: aPath [

	| mode |
	mode := aFileReference permissions posixPermission.
	aFileReference isDirectory
		ifTrue: [ self addDirectoryTo: aPath mode: mode ]
		ifFalse: [ self add: (aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]) to: aPath mode: mode ]
]

{ #category : 'accessing' }
TCCopiedFiles >> archive [
	"What Docker takes."

	| archive |
	archive := TCArchive new.
	entries do: [ :each | each value: archive ].
	^ archive contents
]

{ #category : 'initialization' }
TCCopiedFiles >> initialize [

	super initialize.
	entries := OrderedDictionary new
]

{ #category : 'testing' }
TCCopiedFiles >> isEmpty [

	^ entries isEmpty
]

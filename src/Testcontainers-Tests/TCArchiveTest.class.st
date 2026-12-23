"
I test that TCArchive reads what it writes. That Docker reads it too is tested through TCContainer.
"
Class {
	#name : 'TCArchiveTest',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-Docker',
	#package : 'Testcontainers-Tests',
	#tag : 'Docker'
}

{ #category : 'tests' }
TCArchiveTest >> testDirectoryIsNoFile [

	| archive |
	archive := TCArchive new
		           addDirectoryAt: '/etc' mode: 8r755;
		           add: #[ 1 2 3 ] at: '/etc/some.conf' mode: 8r644;
		           contents.
	self assert: (TCArchive contentsOfFileIn: archive) isNil
]

{ #category : 'tests' }
TCArchiveTest >> testEmptyArchiveHasNoFile [

	self assert: (TCArchive contentsOfFileIn: TCArchive new contents) isNil
]

{ #category : 'tests' }
TCArchiveTest >> testFileOfAnySize [

	#( 0 1 511 512 513 5000 ) do: [ :size |
			| bytes archive |
			bytes := ByteArray new: size withAll: 7.
			archive := TCArchive new
				           add: bytes at: '/etc/some.conf' mode: 8r644;
				           contents.
			self assert: archive size \\ 512 equals: 0.
			self assert: (TCArchive contentsOfFileIn: archive) equals: bytes ]
]

{ #category : 'tests' }
TCArchiveTest >> testPathLongerThanAHeader [

	| path archive |
	path := '/{1}file' format: { ('directory/' repeat: 20) }.
	archive := TCArchive new
		           add: #[ 1 2 3 ] at: path mode: 8r644;
		           contents.
	self assert: (TCArchive contentsOfFileIn: archive) equals: #[ 1 2 3 ].
	self assert: (archive asString includesSubstring: path allButFirst)
]

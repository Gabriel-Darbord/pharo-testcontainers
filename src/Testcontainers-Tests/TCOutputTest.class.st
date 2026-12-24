"
I test how TCOutput reads the blocks in which Docker sends an output.
"
Class {
	#name : 'TCOutputTest',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-Docker',
	#package : 'Testcontainers-Tests',
	#tag : 'Docker'
}

{ #category : 'tests' }
TCOutputTest >> testBlocksOfBothOutputs [

	| output |
	output := TCOutput multiplexed: #[ 1 0 0 0 0 0 0 2 97 10 2 0 0 0 0 0 0 1 98 1 0 0 0 0 0 0 1 99 ].
	self assert: output contents equals: 'a<l>bc' expandMacros.
	self assert: output output equals: 'a<l>c' expandMacros.
	self assert: output errorOutput equals: 'b'
]

{ #category : 'tests' }
TCOutputTest >> testCharacterCutBetweenTwoBlocks [
	"Docker cuts bytes, not characters."

	self assert: (TCOutput multiplexed: #[ 1 0 0 0 0 0 0 1 195 1 0 0 0 0 0 0 1 169 ]) output equals: 'é'
]

{ #category : 'tests' }
TCOutputTest >> testNoOutput [

	self assert: (TCOutput multiplexed: #[  ]) contents equals: ''
]

{ #category : 'tests' }
TCOutputTest >> testPlainOutput [

	| output |
	output := TCOutput plain: 'hello' asByteArray.
	self assert: output contents equals: 'hello'.
	self assert: output output equals: 'hello'.
	self assert: output errorOutput equals: ''
]

{ #category : 'tests' }
TCOutputTest >> testWhatIsNotUtf8DoesNotFail [

	self assert: (TCOutput plain: #[ 104 255 105 200 ]) contents asArray equals: {
			$h.
			(Character value: 16rFFFD).
			$i.
			(Character value: 16rFFFD) }
]

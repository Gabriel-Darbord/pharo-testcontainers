"
I test how ports of this machine are found that no program uses. I need no Docker.

	TCHostPortsTest buildSuite run
"
Class {
	#name : 'TCHostPortsTest',
	#superclass : 'TestCase',
	#category : 'Testcontainers-Tests-Docker',
	#package : 'Testcontainers-Tests',
	#tag : 'Docker'
}

{ #category : 'private' }
TCHostPortsTest >> holdPortAt: anAddress during: aBlock [
	"Listen on a port as another program does."

	| socket port |
	port := (TCHostPorts new freeRangeFor: 1) last.
	socket := Socket newTCP.
	[
		socket listenOn: port backlogSize: 1 interface: anAddress.
		aBlock value: port ] ensure: [ socket destroy ]
]

{ #category : 'tests' }
TCHostPortsTest >> testFreeRange [

	| range |
	range := TCHostPorts new freeRangeFor: 3.
	self assert: range size equals: 18.
	range do: [ :each | self assert: (each between: 32768 and: 49151) ]
]

{ #category : 'tests' }
TCHostPortsTest >> testPortOfAnotherProgramIsNotFree [
	"A program can listen for this machine alone, or on all addresses."

	{
		#[ 127 0 0 1 ].
		#[ 0 0 0 0 ] } do: [ :address | self holdPortAt: address during: [ :port | self deny: (TCHostPorts new isFree: { port }) ] ]
]

{ #category : 'tests' }
TCHostPortsTest >> testRangeWithAPortOfAnotherProgramIsNotTaken [

	self holdPortAt: #[ 127 0 0 1 ] during: [ :port |
			| taken free |
			taken := port - 15 to: port.
			free := TCHostPorts new freeRangeFor: 1.
			self
				assert: ((TCExampleHostPorts trying: {
							  taken.
							  free }) freeRangeFor: 1)
				equals: free ]
]

{ #category : 'tests' }
TCHostPortsTest >> testUDPPortOfAnotherProgramIsNotFree [

	| socket port |
	port := (TCHostPorts new freeRangeFor: 1) first.
	socket := Socket newUDP.
	[
		socket bindTo: #[ 127 0 0 1 ] port: port.
		self deny: (TCHostPorts new isFree: { port }) ] ensure: [ socket destroy ].
	self assert: (TCHostPorts new isFree: { port })
]

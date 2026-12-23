"
I look for ports of this machine that no program uses, for Docker to choose from.

On macOS and Windows, Docker runs in a virtual machine and does not always see that a port of the host is taken. The container then starts, and its port leads to the other program. So I try the ports here first, and give Docker a short range of free ones. Docker takes a port of it that no other container has. I cannot see a program that takes the port after my look.

	TCHostPorts new freeRangeFor: 2

I stay below 49152: macOS and Windows give the ports from there on to any program that connects somewhere. When Docker is on another machine, my look says nothing about its ports, and the Docker there sees them itself.
"
Class {
	#name : 'TCHostPorts',
	#superclass : 'Object',
	#instVars : [
		'random'
	],
	#category : 'Testcontainers-Docker',
	#package : 'Testcontainers',
	#tag : 'Docker'
}

{ #category : 'accessing' }
TCHostPorts >> all [

	^ 32768 to: 49151
]

{ #category : 'private' }
TCHostPorts >> anyRangeOf: aNumber [

	| first |
	first := self all first + (random nextInteger: self all size - aNumber + 1) - 1.
	^ first to: first + aNumber - 1
]

{ #category : 'private' }
TCHostPorts >> can: aSocket have: aPort at: anAddress [
	"Nobody can connect to the socket meanwhile, because it does not listen."

	^ [
		  [
			  aSocket bindTo: anAddress port: aPort.
			  true ]
			  on: SocketError
			  do: [ false ] ] ensure: [ aSocket destroy ]
]

{ #category : 'accessing' }
TCHostPorts >> freeRangeFor: aNumber [
	"Answer consecutive ports, enough for as many ports of a container and for some that another container gets meanwhile. When there are nearly no free ports, Docker looks for one alone."

	100 timesRepeat: [
			| range |
			range := self anyRangeOf: aNumber + 15.
			(self isFree: range) ifTrue: [ ^ range ] ].
	^ self all
]

{ #category : 'initialization' }
TCHostPorts >> initialize [

	super initialize.
	random := Random new
]

{ #category : 'testing' }
TCHostPorts >> isFree: ports [
	"A program can have a port on all addresses or on the one for this machine alone, and the system refuses only the same again."

	^ ports allSatisfy: [ :port |
			  {
				  #[ 0 0 0 0 ].
				  #[ 127 0 0 1 ] } allSatisfy: [ :address |
				  (self can: Socket newTCP have: port at: address) and: [ self can: Socket newUDP have: port at: address ] ] ]
]

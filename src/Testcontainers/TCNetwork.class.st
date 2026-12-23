"
I am a network on which containers reach each other by an alias. The first container that uses me creates me in Docker, and I am removed as containers are.

	| network server |
	network := TCNetwork new.
	server := (TCContainer image: 'nginx:1.31.11-alpine') network: network alias: 'web'; start.
	(TCContainer image: 'alpine:3.25.1')
		network: network;
		command: #( 'wget' '-O-' 'http://web/' );
		start
"
Class {
	#name : 'TCNetwork',
	#superclass : 'Object',
	#instVars : [
		'id',
		'name',
		'session',
		'lifeCycle'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

{ #category : 'operations' }
TCNetwork >> createIn: aSession [
	"Called for each container that joins me: only the first one creates me."

	id ifNotNil: [ ^ self ].
	TCTestService current ifNotNil: [ :service | service addNetwork: self ].
	aSession complete: [
			lifeCycle critical: [
					id ifNil: [
							id := aSession client createNetwork: self name labels: aSession labels.
							session := aSession.
							session addNetwork: self ] ] ]
]

{ #category : 'private' }
TCNetwork >> forget [
	"The next container that joins me creates another network."

	id := nil.
	name := nil
]

{ #category : 'accessing' }
TCNetwork >> id [

	^ id
]

{ #category : 'initialization' }
TCNetwork >> initialize [

	super initialize.
	lifeCycle := Mutex new
]

{ #category : 'accessing' }
TCNetwork >> name [
	"A name nobody else has. Containers use aliases, not this name."

	^ name ifNil: [ name := 'testcontainers-' , UUID new asString ]
]

{ #category : 'operations' }
TCNetwork >> remove [
	"Remove the network. Its containers have to be gone."

	session ifNil: [ ^ self ].
	session complete: [
			lifeCycle critical: [
					id ifNotNil: [
							session client removeNetwork: id.
							session removeNetwork: self.
							self forget ] ] ]
]

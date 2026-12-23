"
I am a network on which containers reach each other by an alias. The first container that joins me creates me in Docker, and the last one that leaves removes me.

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
		'lifeCycle',
		'members'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

{ #category : 'private' }
TCNetwork >> createIn: aSession [

	id := aSession client createNetwork: self name labels: aSession labels.
	session := aSession.
	session addNetwork: self
]

{ #category : 'private' }
TCNetwork >> forget [
	"The next container that joins me creates another network."

	id := nil.
	name := nil.
	members removeAll
]

{ #category : 'accessing' }
TCNetwork >> id [

	^ id
]

{ #category : 'initialization' }
TCNetwork >> initialize [

	super initialize.
	members := IdentitySet new.
	lifeCycle := Mutex new
]

{ #category : 'joining' }
TCNetwork >> joinedBy: aContainer in: aSession [

	aSession complete: [
			lifeCycle critical: [
					members add: aContainer.
					id ifNil: [ self createIn: aSession ] ] ]
]

{ #category : 'joining' }
TCNetwork >> leftBy: aContainer [
	"The container is removed, or was never created."

	lifeCycle critical: [
			members remove: aContainer ifAbsent: [ ].
			(id isNotNil and: [ members isEmpty ]) ifTrue: [
					session client removeNetwork: id.
					session removeNetwork: self.
					self forget ] ]
]

{ #category : 'accessing' }
TCNetwork >> name [
	"A name nobody else has. Containers use aliases, not this name."

	^ name ifNil: [ name := 'testcontainers-' , UUID new asString ]
]

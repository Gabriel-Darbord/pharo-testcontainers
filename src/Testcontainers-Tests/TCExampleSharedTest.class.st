"
I am not a test of the library. TCContainerResourceTest runs my methods, with the resource it gives me. My ids are the containers they saw.
"
Class {
	#name : 'TCExampleSharedTest',
	#superclass : 'TestCase',
	#classInstVars : [
		'resource',
		'ids'
	],
	#category : 'Testcontainers-Tests-SUnit',
	#package : 'Testcontainers-Tests',
	#tag : 'SUnit'
}

{ #category : 'accessing' }
TCExampleSharedTest class >> ids [

	^ ids
]

{ #category : 'accessing' }
TCExampleSharedTest class >> resource [

	^ resource
]

{ #category : 'accessing' }
TCExampleSharedTest class >> resource: aClass [

	resource := aClass.
	ids := OrderedCollection new
]

{ #category : 'accessing' }
TCExampleSharedTest class >> resources [

	^ { resource }
]

{ #category : 'examples' }
TCExampleSharedTest >> fails [

	self class ids add: self class resource current container id.
	self fail: 'on purpose'
]

{ #category : 'examples' }
TCExampleSharedTest >> passes [

	| container |
	container := self class resource current container.
	self class ids add: container id.
	self assert: (container run: 'cat /prepared') output lines size equals: 1
]

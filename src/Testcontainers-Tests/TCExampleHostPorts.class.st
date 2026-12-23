"
I try given ranges of ports, one after the other, instead of ranges by chance.

	(TCExampleHostPorts trying: { 40000 to: 40015. 41000 to: 41015 }) freeRangeFor: 1
"
Class {
	#name : 'TCExampleHostPorts',
	#superclass : 'TCHostPorts',
	#instVars : [
		'ranges'
	],
	#category : 'Testcontainers-Tests-Examples',
	#package : 'Testcontainers-Tests',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
TCExampleHostPorts class >> trying: someRanges [

	^ self new
		  ranges: someRanges;
		  yourself
]

{ #category : 'private' }
TCExampleHostPorts >> anyRangeOf: aNumber [

	^ ranges removeFirst
]

{ #category : 'accessing' }
TCExampleHostPorts >> ranges: someRanges [

	ranges := someRanges asOrderedCollection
]

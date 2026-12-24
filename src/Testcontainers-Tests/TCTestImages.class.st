"
I name the images of the tests, each by its version and its digest, so that a test always runs with the same bytes.

	TCTestImages alpine
"
Class {
	#name : 'TCTestImages',
	#superclass : 'Object',
	#category : 'Testcontainers-Tests-Containers',
	#package : 'Testcontainers-Tests',
	#tag : 'Containers'
}

{ #category : 'accessing' }
TCTestImages class >> alpine [
	"A small Linux with a shell."

	^ 'alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e'
]

{ #category : 'accessing' }
TCTestImages class >> nginx [
	"An HTTP server."

	^ 'nginx:1.31.11-alpine@sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8'
]

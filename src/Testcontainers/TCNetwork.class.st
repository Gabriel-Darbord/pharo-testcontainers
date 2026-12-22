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
		'session'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

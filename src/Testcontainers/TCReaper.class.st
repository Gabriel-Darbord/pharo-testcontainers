"
I am the Ryuk of a session. Ryuk is a container of the Testcontainers projects. It keeps a connection to this image, on which it was told the label of the session. When the connection closes, for whatever reason, it waits ten seconds, removes everything with that label, and removes itself.

	TCSession current prepare; reaper
"
Class {
	#name : 'TCReaper',
	#superclass : 'Object',
	#instVars : [
		'session',
		'container',
		'stream'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

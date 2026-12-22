"
I am one run of an image that uses containers. Everything I create carries a label with my id, and only what carries it is ever removed.

I end when the image quits: I remove what is left. When the image dies without quitting, the reaper does it. An image that was saved and is started again gets a new session, so it does not take the containers of the earlier run for its own.

	TCSession current close

ends the session by hand. The next container starts another one.
"
Class {
	#name : 'TCSession',
	#superclass : 'Object',
	#instVars : [
		'id',
		'client',
		'reaper',
		'containers',
		'networks',
		'sharedContainers',
		'mutex'
	],
	#classInstVars : [
		'current'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

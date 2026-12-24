"
I am signaled when Docker neither has an image nor can pull it: its name is wrong, or it is in a registry that asks for a login.

	[ (TCContainer image: 'no-such-image:1.0') start ]
		on: TCImageNotFound
		do: [ :error | error messageText ]
"
Class {
	#name : 'TCImageNotFound',
	#superclass : 'TCError',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

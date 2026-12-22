"
I am signaled when Ryuk, the container that removes the others once this image is gone, cannot do its work. No other container is started without it, unless one asks for that:

	TCSettings current reaperDisabled: true
"
Class {
	#name : 'TCReaperNotStarted',
	#superclass : 'TCError',
	#category : 'Testcontainers-Errors',
	#package : 'Testcontainers',
	#tag : 'Errors'
}

"
I wait until the health check of an image says that the container is healthy. An image without a health check is an error at once.

	container waitFor: TCWaitForHealthCheck new
"
Class {
	#name : 'TCWaitForHealthCheck',
	#superclass : 'TCWait',
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

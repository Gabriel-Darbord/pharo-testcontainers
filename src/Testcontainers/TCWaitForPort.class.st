"
I wait until a port of a container accepts connections.

Docker itself listens on the port of the host as soon as the container is started, before the service in it does. It then accepts a connection and closes it at once. So I look whether the connection stays open.

	container waitFor: (TCWaitForPort on: 5432)
"
Class {
	#name : 'TCWaitForPort',
	#superclass : 'TCWait',
	#instVars : [
		'port'
	],
	#category : 'Testcontainers-Waiting',
	#package : 'Testcontainers',
	#tag : 'Waiting'
}

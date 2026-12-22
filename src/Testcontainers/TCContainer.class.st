"
I am a container: first its description, then, once started, the running container.

	| web |
	web := (TCContainer image: 'nginx:1.31.11-alpine')
		exposePort: 80;
		copy: 'hello' to: '/usr/share/nginx/html/index.html';
		waitForHttp: '/' onPort: 80;
		start.
	('http://' , (web addressFor: 80)) asUrl retrieveContents.
	web stop

Docker chooses my name and my ports on the host, so that two runs never meet.

A container started in a test is removed at the end of the test. One started elsewhere lives until it is stopped or the image quits.

What I have no message for is reached with #customize:, whose block receives the request sent to Docker:

	container customize: [ :request | (request at: 'HostConfig') at: 'ShmSize' put: 268435456 ]
"
Class {
	#name : 'TCContainer',
	#superclass : 'Object',
	#instVars : [
		'image',
		'command',
		'entrypoint',
		'environment',
		'exposedPorts',
		'labels',
		'files',
		'mounts',
		'networks',
		'waits',
		'customizations',
		'session',
		'id',
		'ports',
		'isWanted',
		'lifeCycle'
	],
	#category : 'Testcontainers-Containers',
	#package : 'Testcontainers',
	#tag : 'Containers'
}

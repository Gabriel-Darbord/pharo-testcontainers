"
I tie containers to the test that starts them. SUnit creates me for each run of tests, by itself, because I am a TestExecutionService. A test class needs no special superclass:

	testSomething
		| redis |
		redis := TCRedis new start.
		...

- I remove the containers and networks of a test when it ends, in whatever way it ends.
- I add the last lines of the logs of its containers to the message of a failure.
- I skip the test when there is no Docker and the settings ask for that.
- I do not count the time a container takes to start in the time limit of the test: waiting for a container has its own limits.

A container started in the setUp of a TestResource is not mine: SUnit runs it outside of any test. See TCContainerResource.
"
Class {
	#name : 'TCTestService',
	#superclass : 'TestExecutionService',
	#instVars : [
		'containers',
		'networks',
		'starting',
		'timeLimit'
	],
	#category : 'Testcontainers-SUnit',
	#package : 'Testcontainers',
	#tag : 'SUnit'
}

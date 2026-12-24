"
I say how to load Testcontainers. It needs nothing that is not in Pharo.

	Metacello new
		githubUser: 'Gabriel-Darbord' project: 'pharo-testcontainers' commitish: 'main' path: 'src';
		baseline: 'Testcontainers';
		load

My groups:
- default: the library.
- Tests: the library and its tests. Most of them need Docker.
- Checks: all of it, with what the scripts of the directory checks run.
"
Class {
	#name : 'BaselineOfTestcontainers',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfTestcontainers',
	#package : 'BaselineOfTestcontainers'
}

{ #category : 'baselines' }
BaselineOfTestcontainers >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'Testcontainers';
				package: 'Testcontainers-Tests' with: [ spec requires: 'Testcontainers' ];
				package: 'Testcontainers-Checks' with: [ spec requires: 'Testcontainers' ];
				group: 'default' with: #( 'Testcontainers' );
				group: 'Tests' with: #( 'default' 'Testcontainers-Tests' );
				group: 'Checks' with: #( 'Tests' 'Testcontainers-Checks' ) ]
]

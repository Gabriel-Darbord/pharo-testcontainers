"
I am a PostgreSQL server. The user, the password and the database are all named postgres by default.

	| postgres |
	postgres := TCPostgreSQL new
		database: 'shop';
		copy: 'CREATE TABLE customer (name text)' to: '/docker-entrypoint-initdb.d/1.sql';
		start.
	postgres url. ""'postgresql://postgres:postgres@127.0.0.1:55001/shop'""
	postgres stop

The image runs the SQL files of the directory /docker-entrypoint-initdb.d before the server is ready.
"
Class {
	#name : 'TCPostgreSQL',
	#superclass : 'TCService',
	#instVars : [
		'user',
		'password',
		'database'
	],
	#category : 'Testcontainers-Services',
	#package : 'Testcontainers',
	#tag : 'Services'
}

{ #category : 'accessing' }
TCPostgreSQL class >> defaultImage [

	^ 'postgres:18.7-alpine@sha256:8b91ad9fee480dd9c050dd82285299bd6922db2a7cf19afb00fdb936ec561ce5'
]

{ #category : 'accessing' }
TCPostgreSQL >> database [

	^ database
]

{ #category : 'describing' }
TCPostgreSQL >> database: aString [

	database := aString.
	self environmentAt: 'POSTGRES_DB' put: aString
]

{ #category : 'initialization' }
TCPostgreSQL >> initialize [
	"While the image prepares the database, a server already answers, but only on its Unix socket. So the question goes to the address 127.0.0.1."

	super initialize.
	self
		user: 'postgres';
		password: 'postgres';
		database: 'postgres';
		waitFor: (TCWaitForCommand command: #( 'pg_isready' '-h' '127.0.0.1' ));
		waitFor: (TCWaitForPort on: self servicePort)
]

{ #category : 'accessing' }
TCPostgreSQL >> password [

	^ password
]

{ #category : 'describing' }
TCPostgreSQL >> password: aString [

	password := aString.
	self environmentAt: 'POSTGRES_PASSWORD' put: aString
]

{ #category : 'accessing' }
TCPostgreSQL >> servicePort [

	^ 5432
]

{ #category : 'accessing' }
TCPostgreSQL >> url [

	^ String streamContents: [ :stream |
		  stream << (self urlWithScheme: 'postgresql' user: user password: password) << '/' << (ZnPercentEncoder new encode: database) ]
]

{ #category : 'accessing' }
TCPostgreSQL >> user [

	^ user
]

{ #category : 'describing' }
TCPostgreSQL >> user: aString [
	"The user is created with all rights."

	user := aString.
	self environmentAt: 'POSTGRES_USER' put: aString
]

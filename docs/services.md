# Services

A service is a container that knows its image, when it is ready, and the address to
give to a client.

| Class | Address | What you can choose |
| --- | --- | --- |
| `TCPostgreSQL` | `url`: `postgresql://postgres:postgres@127.0.0.1:55001/postgres` | `user:`, `password:`, `database:` |
| `TCRedis` | `url`: `redis://127.0.0.1:55002` | |
| `TCMongoDB` | `url`: `mongodb://127.0.0.1:55003` | `user:password:` |
| `TCRabbitMQ` | `url`: `amqp://guest:guest@127.0.0.1:55004` | `user:password:` |
| `TCOpenTelemetryCollector` | `grpcEndpoint`, `httpEndpoint`: `http://127.0.0.1:55005` | `configuration:` |

All of them answer `host` and `port`, for clients that take no URL, and understand
the messages of a [container](containers.md).

```smalltalk
database := TCPostgreSQL new
	image: 'postgres:16.4';
	database: 'shop';
	copy: 'CREATE TABLE customer (name text)' to: '/docker-entrypoint-initdb.d/1.sql';
	start.
P3Client new url: database url
```

Each class pins its default image by a version and a digest: see `defaultImage` on
the class side. Choose the version you use in production with `image:`.

## Details

- **PostgreSQL** runs the SQL files in `/docker-entrypoint-initdb.d` before it is
  ready. The address starts with `postgresql://`; a client that wants another word,
  such as `psql://`, can be given `host`, `port`, `user`, `password` and `database`.
- **MongoDB** lets everybody in, unless you give a user. It is a single server, not a
  replica set.
- **RabbitMQ** runs without its management plugin.
- **OpenTelemetry Collector** receives traces, metrics and logs and writes them in
  full in its log. A test can look for them in `collector log contents`. A
  configuration of your own has to listen on `0.0.0.0`, and to log
  `Everything is ready.`, which the collector does unless you change its log level.

## Write another one

Two methods are enough:

```smalltalk
TCService << #TCMemcached
	package: 'MyProject-Tests'

TCMemcached class >> defaultImage
	^ 'memcached:1.6.32'

TCMemcached >> servicePort
	^ 11211
```

It is ready when its port accepts connections. When this is too early, or the service
needs more, say so in `initialize`:

```smalltalk
TCMemcached >> initialize
	super initialize.
	self
		command: #( 'memcached' '-m' '128' );
		waitForLog: 'server listening'
```

Give the address in the form that clients take:

```smalltalk
TCMemcached >> url
	^ self urlWithScheme: 'memcached'
```

`urlWithScheme:user:password:` adds a user, and encodes the characters that have a
meaning in an address.

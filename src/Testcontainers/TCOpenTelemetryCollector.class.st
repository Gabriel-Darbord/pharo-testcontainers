"
I am an OpenTelemetry Collector. It receives traces, metrics and logs over OTLP, by gRPC and by HTTP, and writes each one in full in its log, where a test finds them.

	| collector |
	collector := TCOpenTelemetryCollector new start.
	collector grpcEndpoint. ""'http://127.0.0.1:55005'""
	collector httpEndpoint. ""'http://127.0.0.1:55006'""
	collector log contents.
	collector stop

Another configuration is given with #configuration:. It has to listen on 0.0.0.0, not on localhost: nothing outside of a container reaches its localhost.
"
Class {
	#name : 'TCOpenTelemetryCollector',
	#superclass : 'TCService',
	#category : 'Testcontainers-Services',
	#package : 'Testcontainers',
	#tag : 'Services'
}

{ #category : 'accessing' }
TCOpenTelemetryCollector class >> defaultImage [

	^ 'otel/opentelemetry-collector:0.167.0@sha256:5aa3a4501ec3748a48ec7bc1558ce8803d8250f3f859cd8fbc789f3f771dac83'
]

{ #category : 'describing' }
TCOpenTelemetryCollector >> configuration: aString [
	"The configuration of the collector, in YAML."

	self copy: aString to: self configurationPath
]

{ #category : 'private' }
TCOpenTelemetryCollector >> configurationPath [

	^ '/etc/testcontainers/collector.yaml'
]

{ #category : 'private' }
TCOpenTelemetryCollector >> defaultConfiguration [
	"JSON is YAML too, and needs no indentation."

	^ '{
	"receivers": { "otlp": { "protocols": {
		"grpc": { "endpoint": "0.0.0.0:4317" },
		"http": { "endpoint": "0.0.0.0:4318" } } } },
	"exporters": { "debug": { "verbosity": "detailed" } },
	"service": { "pipelines": {
		"traces": { "receivers": [ "otlp" ], "exporters": [ "debug" ] },
		"metrics": { "receivers": [ "otlp" ], "exporters": [ "debug" ] },
		"logs": { "receivers": [ "otlp" ], "exporters": [ "debug" ] } } }
}'
]

{ #category : 'accessing' }
TCOpenTelemetryCollector >> grpcEndpoint [
	"For OTLP over gRPC."

	^ self urlWithScheme: 'http'
]

{ #category : 'accessing' }
TCOpenTelemetryCollector >> httpEndpoint [
	"For OTLP over HTTP, without the path of a signal, such as /v1/traces."

	^ 'http://' , (self addressFor: self httpPort)
]

{ #category : 'private' }
TCOpenTelemetryCollector >> httpPort [

	^ 4318
]

{ #category : 'initialization' }
TCOpenTelemetryCollector >> initialize [

	super initialize.
	self
		exposePort: self httpPort;
		command: {
				'--config'.
				self configurationPath };
		configuration: self defaultConfiguration;
		waitForLog: 'Everything is ready.';
		waitFor: (TCWaitForPort on: self servicePort)
]

{ #category : 'accessing' }
TCOpenTelemetryCollector >> servicePort [

	^ 4317
]

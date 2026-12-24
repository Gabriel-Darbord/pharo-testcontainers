# Changelog

## Unreleased

- Start any container from Pharo and use it: `TCContainer` and `TCNetwork`. The
  library talks to the HTTP API of Docker.
- Publish ports on the host that no other program has, also where Docker does not see that
  a port is taken.
- Wait for a port, a line of the log, an HTTP answer, a command or a health check.
- Remove the containers of a test when it ends, share one between tests with
  `TCContainerResource`, and show the end of the log in a failure.
- Remove what is left when the image quits, and with Ryuk when it dies.
- Ready-made services: `TCPostgreSQL`, `TCRedis`, `TCMongoDB`, `TCRabbitMQ` and
  `TCOpenTelemetryCollector`.

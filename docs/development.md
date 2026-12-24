# Development

## Load it

Load all of it from a clone, with the tests and what the [checks](checks.md) need:

```smalltalk
Metacello new
	baseline: 'Testcontainers';
	repository: 'tonel:///path/to/pharo-testcontainers/src';
	load: 'Checks'
```

The groups of the baseline are `default` (the library), `Tests` and `Checks`.

## The parts

| Tag of the package `Testcontainers` | What is in it |
| --- | --- |
| `Docker` | Finding Docker, the requests, the settings |
| `Containers` | `TCContainer`, `TCNetwork`, the session and Ryuk |
| `Waiting` | The conditions |
| `SUnit` | `TCTestService`, which SUnit creates for each run, and the resource |
| `Services` | The ready-made services |
| `Errors` | The errors |

## Rules

- Everything created in Docker goes through a `TCSession`, which gives it its label. Never
  remove anything that is found by its image or its name.
- A container is created in `TCSession>>complete:`. A test can be stopped at any moment, and a
  container whose identifier nobody received would stay.
- Images are pinned by version and digest: those of the tests in `TCTestImages`, those of the
  services in `defaultImage`, Ryuk in `TCSettings>>reaperImage`, and those of the comparison in
  `checks/scenarios.json`. To move one, take the digest of the list of platforms, which
  `docker buildx imagetools inspect` shows, not the one of a single platform.
- The example of the README is `TCReadmeTest`. Change both together.

## CI

`ci.yml` runs the tests and the checks on the released versions of Pharo, and `optional.yml` on the
development version, which can break without a change here. Both use `pharo.yml`. The check to
require is `All jobs passed`.

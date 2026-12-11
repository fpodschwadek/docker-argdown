# Docker Argdown Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Each release names the Argdown version the image contains.

## [1.0.0] - 2026-12-11

Contains Argdown 2.0.0 (`@argdown/cli` 2.0.0, `@argdown/image-export` 2.0.1).

### Added

- Docker image with the Argdown command line tool on Node.js 26 (LTS), Alpine Linux, for `linux/amd64` and `linux/arm64`.
- Map export to PNG, JPG and WebP via the `@argdown/image-export` plugin, with the Liberation Sans font so that text renders correctly.
- Runs as an unprivileged user in `/data`, and works with any `--user` uid.
- Test suite (`test.sh`) covering all export formats, font rendering and user handling.
- GitHub Actions workflow that builds, tests and publishes the image to Docker Hub when a release is published.

[1.0.0]: https://github.com/fpodschwadek/docker-argdown/releases/tag/1.0.0

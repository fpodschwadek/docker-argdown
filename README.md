# Docker Argdown

A Docker image with the [Argdown](https://argdown.org) command line tool, for turning `.argdown` files into argument maps, HTML, JSON and more.

## What the image contains

- [Node.js](https://nodejs.org) 26 (LTS) on Alpine Linux.
- [`@argdown/cli`](https://www.npmjs.com/package/@argdown/cli), the Argdown command line tool.
- [`@argdown/image-export`](https://www.npmjs.com/package/@argdown/image-export), the plugin for exporting argument maps as PNG, JPG and WebP.
- The Liberation Sans font, so that text in PNG, JPG and WebP maps renders correctly.

The image is available for `linux/amd64` and `linux/arm64`.

## Usage

Mount the directory with your Argdown files at `/data` and pass the Argdown command and its arguments:

```bash
docker run --rm -v ./:/data --user "$(id -u):$(id -g)" fpod/argdown map example.argdown ./maps
```

`--user` makes the files Argdown writes belong to you. Without it, the container runs as an unprivileged user, which may not be allowed to write to your directory. Paths are relative to the mounted directory; files outside it are not visible to the container.

Without arguments, the image prints Argdown's help.

### Examples

```bash
# Argument map as PDF (the default), SVG, PNG, JPG, WebP, DOT or GraphML
docker run --rm -v ./:/data --user "$(id -u):$(id -g)" fpod/argdown map example.argdown ./maps
docker run --rm -v ./:/data --user "$(id -u):$(id -g)" fpod/argdown map --format png example.argdown ./maps

# HTML document, JSON, or a web component to embed in a web page
docker run --rm -v ./:/data --user "$(id -u):$(id -g)" fpod/argdown html example.argdown ./html
docker run --rm -v ./:/data --user "$(id -u):$(id -g)" fpod/argdown json example.argdown ./json
docker run --rm -v ./:/data --user "$(id -u):$(id -g)" fpod/argdown web-component example.argdown ./components

# Markdown file with Argdown code blocks to HTML, the code blocks as maps
docker run --rm -v ./:/data --user "$(id -u):$(id -g)" fpod/argdown markdown notes.md ./html

# Write the result to stdout instead of a file
docker run --rm -v ./:/data fpod/argdown json --stdout example.argdown > example.json
```

For all commands and options, run `docker run --rm fpod/argdown --help`, or append `--help` to a command (e.g. `map --help`). The [Argdown command line documentation](https://argdown.org/guide/installing-the-commandline-tool.html) explains them in detail, including configuration files, which work as usual when they are in the mounted directory.

A shell alias saves typing:

```bash
alias argdown='docker run --rm -v ./:/data --user "$(id -u):$(id -g)" fpod/argdown'
argdown map --format svg example.argdown ./maps
```

## Building and testing

```bash
bash test.sh               # build the image as argdown-test and run the tests
bash test.sh --no-build    # test an already built image
```

The Argdown versions are set as build arguments in the `Dockerfile`.

## Licence

The build files in this repository are licensed under the [European Union Public Licence v. 1.2](LICENCE.txt) (EUPL 1.2).

The Docker image built from these files contains third-party software under its own licences, including [Argdown](https://github.com/argdown/argdown) (MIT), [Node.js](https://github.com/nodejs/node) (MIT), their dependencies, and the packages of the base image. As with any Docker image, it is the user's responsibility to ensure that their use of the image complies with the licences of all software it contains.

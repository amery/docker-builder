# docker-builder

A sophisticated Docker image build system with automatic Makefile generation
and intelligent container runtime management. Provides base images for
development environments including VS Code DevContainers.

## Features

- **Dynamic Build System**: Automatically discovers and builds Docker images
- **Smart Container Runtime**: Intelligent workspace detection and volume
  management
- **Multiple Development Stacks**: Ubuntu, Go, Node.js, Android, and more
- **VS Code Integration**: Pre-configured DevContainer base images
- **Tag Management**: Automatic tracking and garbage collection of image tags

## Quick Start

### Installation

```bash
mkdir -p ~/projects/docker
cd ~/projects/docker
git clone https://github.com/amery/docker-builder
ln -s $PWD/docker-builder/bin/docker-builder-run ~/bin/docker-builder-run
ln -s $PWD/docker-builder/bin/x ~/bin/x
```

### Building Images

```bash
cd docker-builder
make                    # Build all images
make quay.io/amery/docker-golang-builder-latest  # Build specific image
make tags-gc           # Clean up obsolete tags
```

### Using the Runtime Scripts

docker-builder provides two complementary scripts in `bin/`:

#### `docker-builder-run`

Intelligent Docker container execution wrapper:

```bash
# Run command in auto-detected container
docker-builder-run make test

# Force rebuild and run
DOCKER_BUILD_FORCE=true docker-builder-run npm install

# Use specific image
DOCKER_ID=quay.io/amery/docker-ubuntu-builder:24.04 docker-builder-run bash

# Extract run-hook.sh template from image (replace IMAGE with image name)
docker run --rm IMAGE --run-hook > docker/run-hook.sh
```

Options come before the command:

| Option      | Purpose
|-------------|----------------------------------------------------------
| `-l`        | Print the resolved image's labels and exit
| `-p <port>` | Expose a port; repeatable, same syntax as `DOCKER_EXPOSE`
| `-r`        | Sudo mode — skip the drop to the workspace user
| `-x`        | Trace the script's own execution (`set -x`)
| `--pull`    | Refresh the image first, as `DOCKER_BUILD_FORCE` does
| `-V`        | Print the version and exit
| `--`        | End of options; the command follows

The first unrecognised argument ends option parsing too, so
`docker-builder-run make test` needs no `--`.

The image is resolved before anything else runs: one already present is
used as it stands, a missing one is pulled by name, and `--pull`
refreshes it. In `DOCKER_DIR` mode that applies to the `FROM` bases the
Dockerfile names rather than to the image being built.

`docker-builder-run` automatically updates embedded `run-hook.sh`
templates when SHA256 mismatches are detected.

**Warning:** Local modifications to `run-hook.sh` are overwritten.

To disable: `LABEL docker-builder.run-hook.sha256="-"` (or `""`, `"disabled"`)

#### `x`

Workspace-aware script finder and executor that locates and calls
`run.sh`:

```bash
# Execute run.sh from anywhere in the workspace
x make test

# Find workspace root
x --root

# Run commands in a different workspace
x -C /path/to/workspace make test

# Pass through if no run.sh found
x echo "hello"
```

The `x` script searches for `run.sh` by checking:

1. Git/repo workspace root for `run.sh`
2. Parent directories for executable `run.sh`
3. Falls back to direct command execution if none found

The `x` script works with project-specific `run.sh` files that typically
invoke `docker-builder-run`, enabling a clean execution chain from host to
container.

#### Persistent containers

An image's entrypoint can hold a container open instead of running a
single command, so subsequent `docker exec`s reuse it rather than
starting fresh:

- **`entrypoint.sh -N`** runs the normal init (creates the workspace
  user, assembles the login profile) and then idles as PID 1. Paired
  with `docker run -d --rm`, the container stays up while in use and is
  removed when stopped.
- **`user-exec [-r] [-C dir] [--] [command…]`** (installed at
  `/usr/local/bin/user-exec`) runs the command — arguments preserved —
  as the workspace user under a login shell, after chdir'ing to `-C`, so
  `docker exec <container> user-exec -C "$PWD" -- <cmd>` lands exactly
  like a fresh run. `-r` (sudo mode) runs the command as root instead,
  keeping the workspace user's environment — their HOME and the
  `SUDO_*` context.

`-N` reads the `USER_NAME`/`USER_UID`/`USER_GID`/`USER_HOME` and `WS`
environment `docker-builder-run` already provides at start and bakes the
identity into `user-exec`; a reattach then needs only `-C` and the
command — no per-exec environment.

## Available Images

### Base Images

- **ubuntu/{16.04,18.04,20.04,22.04,24.04,26.04}** - Base Ubuntu environments
- **ubuntu-x11/{20.04,22.04,24.04,26.04}** - Ubuntu with X11 forwarding

### Development Environments

- **golang/{1.18-1.27}** - Go development environments
- **nodejs/{24,26}** - Node.js with pnpm (lts→24, current→26)
- **ubuntu-nodejs-golang/{22.04,24.04,26.04}** - Combined Go + Node.js

### VS Code DevContainers

- **ubuntu-vsc-base/{24.04,26.04}** - Base for VS Code development
- **ubuntu-vsc-golang/{24.04,26.04}** - Go in VS Code
- **ubuntu-vsc-nodejs/{24.04,26.04}** - Node.js in VS Code
- **ubuntu-vsc-nodejs-golang/{24.04,26.04}** - Full stack VS Code

### Specialized

- **android/11** - Android SDK development
- **ubuntu-android/26.04** - Android SDK on Ubuntu (latest→26.04)
- **ubuntu-cordova/26.04** - Cordova and Node.js on ubuntu-android
  (latest→26.04)
- **ubuntu-android-studio/latest** - Android Studio with SDK
- **poky/{18.04,24.04,26.04}** - Yocto/OE builds (latest→26.04)
- **poky-nodejs-golang/26.04** - Yocto/OE with Node.js and Go (latest→26.04)
- **apptly/{24.04,26.04}** - Apptly development base (latest→26.04)

## Build System

### Make Targets

The build system provides several make targets for managing images:

#### Build Targets

- `make quay.io/amery/docker-<name>-builder` - Build all versions of an
  image
- `make quay.io/amery/docker-<name>-builder-<version>` - Build one
  version
- Images are automatically tagged as both `:latest` and `:<version>`
  (e.g., `:24.04`)

#### Examples

```bash
# Build all versions of an image
make quay.io/amery/docker-ubuntu-builder

# Build one specific version
make quay.io/amery/docker-ubuntu-builder-24.04

# Bypass Docker layer cache (e.g. refresh base images)
make FORCE=1 quay.io/amery/docker-golang-builder-1.25

# Bypass all caching: clear that family's markers, then the layer cache
rm .image-docker-golang-builder-*
make FORCE=1 quay.io/amery/docker-golang-builder
```

#### Multi-Architecture Builds

The normal build produces a multi-architecture manifest (amd64 + arm64)
and pushes it to the registry. This requires a `multiarch-native` buildx
builder and registry authentication (`docker login quay.io`). While
developing an image you can opt out with an empty `BUILDER` (see below);
that leaves the normal build untouched.

See [Prerequisites for Cross-Platform Builds][cross-platform-prereq]
for builder setup instructions.

```bash
# Default: builds amd64+arm64, pushes to registry
make quay.io/amery/docker-ubuntu-builder-24.04

# Use a different builder
make BUILDER=mybuilder quay.io/amery/docker-ubuntu-builder-24.04

# Dev build: verify a change locally before committing (not pushed)
make BUILDER= quay.io/amery/docker-ubuntu-builder-24.04
```

An empty `BUILDER` is the development exception, for checking a change
builds and runs before you commit it. It builds for the host
architecture alone and loads the image into the local daemon untagged
(its ID lands in the `.image-<name>.local` marker, so
`DOCKER_ID="$(cat .image-<name>.local)" docker-builder-run bash` runs
it). The build is single-target — base images are pulled, not rebuilt.
Nothing is pushed and no tag persists, so `docker image prune` reclaims
the image.

The `.local` suffix keeps the modes apart, so publishing an image you
have just built locally works as usual.

For detailed information about the build system mechanics, caching behavior,
and troubleshooting, see [Build System Mechanics][build-system-mechanics].

## Environment Variables

### Make Variables

| Variable           | Purpose
|--------------------|-----------------------------------------------------
| `DOCKER`           | Docker command (default: `docker`)
| `FORCE`            | Bypass Docker layer cache (`--no-cache`)
| `BUILDER`          | Buildx builder name (default: `multiarch-native`; empty = local build)
| `DOCKER_BUILD_OPT` | Extra `docker buildx build` args (default: `--progress=plain`)

### `docker-builder-run` Configuration

| Variable             | Purpose
|----------------------|-----------------------------------------------------------
| `DOCKER_DIR`         | Directory containing Dockerfile to build
| `DOCKER_ID`          | Image reference — a tag or an image ID — to run instead of building
| `DOCKER_BUILD_FORCE` | Force rebuild/repull of the image
| `DOCKER_RUN_ENV`     | Environment variables to pass through to container
| `DOCKER_RUN_VOLUMES` | Additional directories or files to mount in container
| `DOCKER_RUN_WS`      | Override automatic workspace detection
| `DOCKER_BUILD_OPT`   | Extra build args (default: none with buildx, `--rm` without it)
| `DOCKER_EXTRA_OPTS`  | Extra options to pass to `docker run`
| `DOCKER_EXPOSE`      | Ports to expose (e.g., "8080" or "8080:8080/tcp")
| `USER_AMBIENT_CAPS`  | Capabilities to raise into the workspace user's ambient set, so a `--cap-add` survives the drop from root (default: auto-detect; see [Capability Passthrough][capability-passthrough])

## Project Structure

```text
docker-builder/
├── Makefile              # Main build orchestrator
├── config.mk            # User configuration
├── bin/
│   ├── docker-builder-run  # Container runtime wrapper
│   └── x                   # Workspace-aware run.sh finder
├── scripts/             # Build automation scripts
├── docker/              # Image definitions
│   ├── ubuntu/         # Base Ubuntu images
│   ├── golang/         # Go development images
│   ├── nodejs/         # Node.js images
│   └── ...            # Other image types
└── LICENCE.txt         # MIT License
```

## Troubleshooting

### Python Dependencies in Docker Images

When building images that require Python packages (e.g., nanopb, sphinx):

1. **Give the tool a virtual environment.** Never install into the system
   interpreter:

   ```dockerfile
   ENV TOOL_VENV=/opt/tool-env
   RUN python3 -m venv $TOOL_VENV \
       && $TOOL_VENV/bin/pip install --no-cache-dir package==version
   ```

2. **Decide whether that venv isolates or inherits.** Isolation suits
   pure-Python dependencies. Where one carries a compiled extension —
   protobuf, the clang bindings — install the distro's build with apt and
   let the venv see it:

   ```dockerfile
   RUN apt-get install -y --no-install-recommends python3-package \
       && python3 -m venv --system-site-packages $TOOL_VENV
   ```

   A wheel is built for the interpreters that existed when it was
   published, so on a newer Ubuntu it either has no wheel at all or
   installs one the running Python refuses to load. Pinning an older
   release does not help — it is the same wheel. The distro builds its
   Python packages against its own interpreter, so they always match.

3. **Ask the interpreter for its paths** instead of writing them out. A
   `python3.12` inside a path is a version pin nothing declares:

   ```dockerfile
   RUN site_packages="$($TOOL_VENV/bin/python3 -c \
           'import sysconfig; print(sysconfig.get_paths()["purelib"])')"
   ```

4. **Update script shebangs** to use venv Python:

   ```dockerfile
   RUN sed -i "1s|^#!/usr/bin/env python3|#!$TOOL_VENV/bin/python3|" \
       /usr/bin/script
   ```

5. **Add venv to PATH** for runtime access:

   ```dockerfile
   RUN echo "export PATH=\"$TOOL_VENV/bin:\$PATH\"" >> /etc/profile.d/tool.sh
   ```

### Common Build Issues

- **Version Conflicts**: System packages (apt) may conflict with pip
  packages. Give each tool a venv, and let it inherit the system ones only
  where the distro's build is the one wanted.
- **Missing Modules**: If you see "ModuleNotFoundError", ensure the Python
  path includes the installation directory.
- **API Changes**: Pin versions when tools break due to API changes
  (e.g., protobuf's RegisterExtension removal). Pin for API compatibility,
  never to make a package work on the running interpreter — that is what
  the distro build is for.
- **Unloadable Library**: A binding that dlopens a bare soname, as the
  `clang` bindings do with `libclang.so`, needs the distro's own binding
  package. Ubuntu ships only the versioned name, so the PyPI release
  imports and then fails at the first use.

## Best Practices

### Dockerfile Conventions

1. **Environment Variables**
   - Define versions as ENV variables (e.g., `ENV TOOL_VERSION=1.2.3`)
   - Define paths as ENV variables (e.g., `ENV TOOL_VENV=/opt/tool-env`)
   - Use these variables consistently throughout the Dockerfile

2. **Layer Optimization**
   - Order layers from least to most frequently changing
   - Combine related RUN commands with `&&`
   - Remove build artifacts in the same layer they're created

3. **Dependency Management**
   - System packages: Use apt with `--no-install-recommends`
   - Python packages: Use virtual environments to avoid conflicts
   - Clean up: `apt-get clean`, `rm -rf /var/lib/apt/lists/*`

4. **Documentation**
   - Add comments explaining non-obvious decisions
   - Document why specific versions are pinned
   - Include usage examples in comments

## Integration with Other Projects

docker-builder serves as the foundation for various development environments:

- **[amery/dev-env][dev-env]** - VS Code
  DevContainer environment using docker-builder base images
- Custom development environments can extend any of the provided base images

## Documentation

- [AGENTS.md][agent-file] - Technical implementation details for AI agents
  and developers
- [DESIGN.md][design-file] - Architecture internals and design patterns
- [CONTRIBUTING.md][contributing-file] - Guidelines for contributing to the
  project
- [LICENCE.txt][licence-file] - MIT License

## Contributing

See [CONTRIBUTING.md][contributing-file] for detailed guidelines.

## License

MIT License - see [LICENCE.txt][licence-file] for details

[dev-env]: https://github.com/amery/dev-env
[agent-file]: ./AGENTS.md
[build-system-mechanics]: ./AGENTS.md#build-system-mechanics
[cross-platform-prereq]: ./AGENTS.md#prerequisites-for-cross-platform-builds
[capability-passthrough]: ./AGENTS.md#capability-passthrough
[design-file]: ./DESIGN.md
[contributing-file]: ./CONTRIBUTING.md
[licence-file]: ./LICENCE.txt

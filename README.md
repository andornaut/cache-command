# cache-command

[![Test](https://github.com/andornaut/cache-command/actions/workflows/test.yml/badge.svg)](https://github.com/andornaut/cache-command/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/license/MIT)

Run a command and cache its results.

Tested on Linux and macOS.

`./cache-command [OPTIONS] -- COMMAND` saves the stdout, stderr, and exit code of COMMAND in a cache and
returns the same on subsequent invocations.

On a cache miss, COMMAND's output is captured to the cache and then replayed, so it is **not** streamed
live: nothing is printed until COMMAND exits. Cache hits replay the stored output immediately.

Concurrent cache misses are safe: each run executes independently in a private temporary directory,
and the result is published into the cache with a single atomic rename. Do not expire, purge, or remove
an entry concurrently with a cache hit: doing so can remove files before the hit finishes replaying them.
(If a run is `SIGKILL`ed while publishing, a `<cache>.lock` directory may be left behind, which blocks
cache updates for that COMMAND until it is removed, e.g. with `-r`.)

The cache key hashes only COMMAND's argument vector. The working directory, environment, standard input,
executable contents, and external state are not included. Use `-e` or `-p` when any of these can change
the result. stdout and stderr are stored separately and replayed stdout first, so their original
interleaving is not preserved.

```bash
$ echo -e '#!/bin/bash\n echo stdout; sleep 5; echo stderr >&2; exit 1' > five-seconds
$ chmod 755 five-seconds
$ TIMEFORMAT=%R
$ time ./five-seconds ; echo "Exit code: $?"
stdout
stderr
5.004
Exit code: 1

$ time ./cache-command -- ./five-seconds ; echo "Exit code: $?"
stdout
stderr
5.012
Exit code: 1

$ time ./cache-command -- ./five-seconds ; echo "Exit code: $?"
stdout
stderr
0.010
Exit code: 1
```

The default cache base is `${XDG_RUNTIME_DIR}/cache-command`, `${XDG_CACHE_HOME}/cache-command`, or
`${HOME}/.cache/cache-command`, using the first variable that is set. The default base must be owned by
you, must not be a symlink, and is set to mode `700`. Cache files are owner-only. A custom `-b PATH`
should also be private if the command outputs sensitive information.

Inspired by [this StackOverflow answer](https://unix.stackexchange.com/a/334568).

## Requirements

- [bash](https://www.gnu.org/software/bash/) (tested with v4.4.19)
- Coreutils or compatible BSD utilities: `basename`, `cat`, `chmod`, `date`,
  [mkdir](https://linux.die.net/man/1/mkdir), [mktemp](https://linux.die.net/man/1/mktemp), `mv`, `rm`,
  [stat](https://linux.die.net/man/1/stat), and either [sha256sum](https://linux.die.net/man/1/sha256sum)
  or `shasum`. The script uses `sha256sum` when available and falls back to `shasum -a 256`, which is
  included with macOS.

## Installation

```bash
make install
```

This installs to `${HOME}/.local/bin` without `sudo`. Ensure that directory is on your `PATH`.
For a system-wide installation, run:

```bash
make install PREFIX=/usr/local SUDO=sudo
```

Use the same `PREFIX` and `SUDO` values with `make uninstall`. `DESTDIR` is supported for staged installs.

## Usage

```bash
$ ./cache-command -h
Usage: cache-command [-b PATH] [-e SECONDS] [-h] [-p] [-r] [-v] -- COMMAND
```

| Option       | Description                                                            |
| ------------ | ---------------------------------------------------------------------- |
| `-b PATH`    | Base directory for the cache (default: see above)                      |
| `-e SECONDS` | Cache expiration in seconds                                            |
| `-h`         | Print help text                                                        |
| `-p`         | Purge the cache for a particular command; cannot be combined with `-r` |
| `-r`         | Remove the base directory; cannot be combined with `-p` or `COMMAND`   |
| `-v`         | Print verbose output to aid with debugging                             |

## Development

Run `make check` with Docker to check shell scripts, Markdown and Prettier formatting.
The native command `./tests/test_cache_command` checks cache behavior, including overlapping publication and concurrent calls.
`./tests/test_cache_command --interleaved` runs the publication check alone.
No build check is declared.

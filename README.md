# copy & past

[![CI](https://github.com/BMTLab/copy-past/actions/workflows/ci-main.yml/badge.svg)](https://github.com/BMTLab/copy-past/actions/workflows/ci-main.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

Copy to the clipboard and paste from it in the terminal, on Wayland and X11:
`pbcopy` and `pbpaste` for Linux, which also detect images and JSON.

```bash
echo 'hello' | copy             # write to clipboard
past                            # read from clipboard
cat data.json | copy            # detected as application/json (jq parses it)
cat picture.png | copy          # detected as image/png (magic bytes)
ls --color=always | copy        # ANSI codes stripped automatically
```

## Features

- **Wayland and X11**: finds `wl-clipboard`, `xclip` or `xsel` by itself.
- **Clean text**: takes colors and other ANSI codes out, so a paste into an app is readable.
- **Types**: detects PNG, JPEG, GIF, BMP, WebP, and JSON through `jq`.
- **Made for scripts**: each kind of failure has its own exit code, and nothing asks a question.
- **Few dependencies**: Bash, the basic system tools and one clipboard program.
- **Tested**: more than 270 tests, which never touch your clipboard.

## Requirements

- Linux. CI tests Ubuntu, and macOS with stand-ins for the clipboard programs.
- **Bash** 4.4 or newer.
- One clipboard program:
  - Wayland: [`wl-clipboard`](https://github.com/bugaevc/wl-clipboard)
  - X11: `xclip` or `xsel`; `wl-clipboard` is not enough there
- Optional: `jq`, which the detection of JSON needs.

There is no support for `pbcopy`:
macOS needs a newer Bash, as from Homebrew, and `xclip` or `xsel` with XQuartz.

## Installation

From a release, as copies:

```bash
version=v3.0.1
url="https://github.com/BMTLab/copy-past/releases/download/${version}"
curl -LO "${url}/copy-past-${version}.tar.gz"
curl -LO "${url}/copy-past-${version}.tar.gz.sha256"
sha256sum --check "copy-past-${version}.tar.gz.sha256"
tar -xzf "copy-past-${version}.tar.gz"
make -C "copy-past-${version}" install INSTALL_MODE=copy
```

`gh attestation verify copy-past-v3.0.1.tar.gz --repo BMTLab/copy-past`
also checks where the tarball was built.

From a clone, as links into it, so keep the clone:

```bash
git clone https://github.com/BMTLab/copy-past.git
make -C copy-past install
```

Both ways install `copy` and `past` into `~/.local/bin`, without sudo.
If that folder is not on your `PATH`, add it.
`make install PREFIX=/usr/local` installs for all users, and asks for sudo.

You can also `source` both files in your `~/.bashrc`, to use them as functions.
This works in bash only: in zsh, install them.

### Update or remove

- To update links, run `git pull` in the clone.
- To update copies, install the new release the same way.
- To go from links to copies, run `make reinstall INSTALL_MODE=copy`.
- To remove both programs, run `make uninstall`, with the `PREFIX` of the install.
- To see the version, run `grep '^# Version' "$(command -v copy)"`.

## Quick start

```bash
# ─── Text ────────────────────────────────────────────
copy 'Hello world'                  # argument mode
pwd | copy                          # pipe mode
ls --color=always | copy            # colors stripped automatically
ls --color=always | copy --raw      # keep ANSI codes
echo '  spaced  ' | copy --trim     # strip surrounding whitespace
date | copy --append                # append to existing clipboard

# ─── JSON ────────────────────────────────────────────
cat data.json | copy                # auto-detected (needs jq)
cat data.json | copy --json         # explicit, skips jq parsing
echo '{"looks": "like JSON"}' \
  | copy --no-auto                  # copied as text

# ─── Images ──────────────────────────────────────────
cat picture.png | copy              # auto-detected as image/png
grim -g "$(slurp)" - | copy         # screenshot in clipboard
past --image > screenshot.png       # save image from clipboard

# ─── Reading ─────────────────────────────────────────
past                                # print to stdout
cd "$(past)"                        # use clipboard inline
past | jq .                         # pipe to another tool
```

<img width="877" height="388" alt="Screenshot_20251123_175944" src="https://github.com/user-attachments/assets/03ec4386-4a83-42e7-93fe-d4f1f5d0dee6" />

> [!NOTE]
> Both tools use the **CLIPBOARD** selection
> (the one that survives between apps),
> not the X11 PRIMARY selection.

## Reference

### `copy`: write to clipboard

```text
copy [options] [text...]
echo 'text' | copy
```

The arguments win over stdin:
copy reads stdin only when no text comes as arguments,
so a script or an AI agent can pass text without a terminal.

#### Options

| Option                       | Description                                           |
| ---------------------------- | ----------------------------------------------------- |
| `-h`, `--help`               | Show inline help and exit.                            |
| `-r`, `--raw`                | Preserve ANSI escape sequences.                       |
| `-a`, `--append`             | Append to the existing clipboard content (text only). |
| `--trim`                     | Trim leading/trailing whitespace (text only).         |
| `--type MIME`                | Set the clipboard MIME type explicitly.               |
| `-j`, `--json`               | Shortcut for `--type application/json --raw`.         |
| `--image[=FORMAT]`           | Copy binary image data; default `png`.                |
| `--no-auto`                  | Disable automatic MIME detection.                     |
| `-d`, `--debug`, `--verbose` | Print debug lines on stderr.                          |
| `--`                         | End of options; remaining arguments are text.         |

- Options go before the text, each as a word of its own: `-r -a`, not `-ra`.
- Several words are joined with one space, and no newline is added.
- A pipe keeps its last newline: `--trim` or `copy "$(pwd)"` drops it.
- `--append` adds no newline between the old and the new text,
  and turns the detection off.
- `--image` does not check the data: for a JPEG write `--image=jpg`, or leave the option out.
  SVG, TIFF and AVIF are never detected, so name them, as `--image=svg`.

#### Automatic MIME detection

`copy` inspects the first bytes of the payload by default:

- **PNG, JPEG, GIF, BMP and WebP** are detected by their first bytes.
  Text that starts with `BM` or `GIF8` looks like an image too:
  copy it with `--no-auto`.
- **JSON** is detected when the payload starts with `{` or `[`
  **and** parses cleanly with `jq`.
  Without `jq` the JSON path is skipped silently.
- Anything else is copied as plain text.

An explicit `--type` / `--json` / `--image`
always wins over auto-detection,
and `--no-auto` disables it entirely.

> [!IMPORTANT]
> When copying **secrets** (tokens, passwords),
> prefer pipe mode: `printf '%s' "$TOKEN" | copy`.
> Passing secrets as arguments may leak them
> into shell history and process lists.
>
> While it runs, `copy` keeps the data in a temporary file that only you can read.
> If you stop it, as with Ctrl+C, that file can stay in `/tmp`.

#### Exit codes

| Code | Constant                  | Meaning                                          |
| ---- | ------------------------- | ------------------------------------------------ |
| `0`  | (none)                    | Success.                                         |
| `1`  | `COPY_ERR_GENERAL`        | A general error, such as no temporary file.      |
| `2`  | `COPY_ERR_USAGE`          | Invalid usage or unknown option.                 |
| `3`  | `COPY_ERR_NO_BACKEND`     | No suitable clipboard utility found.             |
| `4`  | `COPY_ERR_BACKEND_FAILED` | The backend failed, or `--append` read nothing.  |
| `5`  | `COPY_ERR_TYPE_MISMATCH`  | Incompatible options or unsupported MIME type.   |
| `70` | `COPY_ERR_INTERNAL`       | A bug in copy: please report it.                 |

Both programs also end with 130 at Ctrl+C and with 143 at TERM,
and `past` with 141 where the reader of its output stops early, as `head` does.

### `past`: read from clipboard

```text
past [options]
```

Prints the text of the clipboard as it is, with no extra newline.
Read an image with `past --image`:
without it, `past` can lose bytes of binary data on Wayland.

#### Options

| Option                       | Description                                    |
| ---------------------------- | ---------------------------------------------- |
| `-h`, `--help`               | Show inline help and exit.                     |
| `--type MIME`                | Request a specific MIME type from the backend. |
| `-j`, `--json`               | Shortcut for `--type application/json`.        |
| `--image[=FORMAT]`           | Read binary image data; default `png`.         |
| `-d`, `--debug`, `--verbose` | Print debug lines on stderr.                   |

#### Exit codes

| Code | Constant                  | Meaning                                          |
| ---- | ------------------------- | ------------------------------------------------ |
| `0`  | (none)                    | Success.                                         |
| `1`  | `PAST_ERR_GENERAL`        | Generic error.                                   |
| `2`  | `PAST_ERR_USAGE`          | Invalid usage or unknown argument.               |
| `3`  | `PAST_ERR_NO_BACKEND`     | No suitable clipboard utility found.             |
| `4`  | `PAST_ERR_BACKEND_FAILED` | The backend failed, as on an empty clipboard.    |
| `5`  | `PAST_ERR_TYPE_MISMATCH`  | Backend cannot handle the requested MIME type.   |
| `70` | `PAST_ERR_INTERNAL`       | A bug in past: please report it.                 |

## Backend override

Both scripts honor the `COPY_PAST_BACKEND` environment variable:

```bash
ls | COPY_PAST_BACKEND=xclip copy        # one-shot override
export COPY_PAST_BACKEND=wl-clipboard    # whole shell session
```

Accepted values: `wl-clipboard` (or `wayland`), `xclip`, `xsel`.
Unknown values fail with `COPY_ERR_USAGE` / `PAST_ERR_USAGE`,
and a program that is not installed with `COPY_ERR_NO_BACKEND` / `PAST_ERR_NO_BACKEND`.

### Feature support matrix

| Feature                  | `wl-clipboard` | `xclip` | `xsel` |
| ------------------------ | :------------: | :-----: | :----: |
| Plain text round-trip    |       ✅       |   ✅    |   ✅   |
| `--type MIME`            |       ✅       |   ✅    |   ❌   |
| `-j` / `--json`          |       ✅       |   ✅    |   ❌   |
| `--image[=FORMAT]`       |       ✅       |   ✅    |   ❌   |
| Auto-detected MIME       |       ✅       |   ✅    |   ❌   |

`xsel` takes plain text only.
Any `--type`, `--json` or `--image` fails there with code 5,
and so does JSON or an image that `copy` detects:
add `--no-auto` to copy JSON as text.

## Debug logging

Pass `-d`, `--debug`, or `--verbose` to either tool
to print structured event lines on stderr:

```text
[copy debug] event=options-parsed raw=0 trim=0 append=0 auto=1 mime=<none> positional-count=0
[copy debug] event=options-validated auto=1
[copy debug] event=backend-resolved backend=wl-copy
[copy debug] event=auto-detect-start buffer=/tmp/copy-auto.5TphZO
[copy debug] event=auto-detect mime=image/png
[copy debug] event=auto-detect-binary mime=image/png action=stream-buffer
[copy debug] event=done mode=auto-binary
```

The format is a stable contract:
each line starts with `[copy debug]` or `[past debug]`,
followed by `event=NAME` and zero-or-more `key=value` pairs.
Values that contain whitespace are wrapped in single quotes.

Without the flag, the tools write only errors to stderr.

## Recipes

```bash
# Round-trip transformation
past | tr 'a-z' 'A-Z' | copy

# Yank from fzf, jump to it later
ls | fzf | copy
cd "$(past)"

# Save clipboard image to a file
past --image > clipboard.png

# Append output of multiple commands
grep ERROR app1.log | copy
grep ERROR app2.log | copy --append
past > all-errors.log

# Useful aliases
alias cpath='pwd | copy'
alias clast='fc -ln -1 | copy --trim'    # the last command, in bash
```

## Troubleshooting

**`copy: no clipboard backend found`**
Install one of `wl-clipboard`, `xclip`, or `xsel`,
and make sure it is on `$PATH`.
On X11, `wl-clipboard` is not enough: install `xclip` or `xsel`.

**Pasted text contains garbage like `[31m`**
You are likely passing `--raw` or relying on an older release.
Drop the flag: `copy` strips ANSI codes by default.

**A letter `B` is left in the text**
`tput sgr0` writes a code that `copy` removes only in part, as in `boldB`.
`ls`, `grep` and `git` do not write it.

**An image is broken after `copy --type image/png`**
`--type` still takes ANSI codes out, which damages binary data.
Use `copy --image`, or `copy` alone: both keep every byte.

**`--trim` leaves the spaces around JSON**
It does nothing where `copy` detects JSON. Add `--no-auto`.

**Running over SSH**
The tools use the clipboard of the machine where they run.
Without a desktop session there, as over SSH or in cron, they fail with code 3 or 4.
To reach your own clipboard, try `ssh -X`, with `xclip` or `xsel` on the server.

## Development

```bash
make check             # lint + lint-workflows + format-check + tests (CI gate)
make test              # full bats suite (unit + integration)
make test-unit         # unit suite only (fast)
make test-integration  # integration suite only
make lint              # shellcheck only
make lint-workflows    # actionlint + zizmor on .github
make format            # rewrite scripts with shfmt
make check-deps        # show runtime + dev tooling status
```

With [GNU parallel](https://www.gnu.org/software/parallel/) installed,
the test targets run the test files at the same time,
and with 16 CPUs or more the tests of each file too;
`make test BATS_JOBS='--jobs 1'` runs them one by one.

The tests need a clone, bats 1.11 or newer, `xxd` and `perl`:

- `tests/unit/` tests the functions of both files;
- `tests/integration/` runs copy, past and the Makefile as programs;
- `tests/support/` holds the stand-ins for the clipboard programs.

## License

[MIT](./LICENSE).

The scripts are provided **as is**, without warranty of any kind.
Always verify clipboard contents in security-sensitive workflows.

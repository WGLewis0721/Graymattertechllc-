# Installing YearOS

YearOS is a macOS app (macOS 14 Sonoma or later, Apple Silicon or Intel). Releases are published on GitHub with a one-line installer.

## Install (people and agents)

```sh
curl -fsSL https://github.com/WGLewis0721/Graymattertechllc-/releases/latest/download/install.sh | bash
```

The installer:
1. downloads `YearOS-macOS.zip` from the latest YearOS release over HTTPS
2. checks its SHA-256 against `YearOS-macOS.zip.sha256`, and verifies the app's code signature
3. quits a running copy if there is one, then installs `YearOS.app` into `/Applications`, or `~/Applications` if `/Applications` isn't writable
4. clears the download quarantine flag (the build isn't notarized) and registers the app with Launch Services
5. opens YearOS

It's non-interactive, needs no `sudo`, and is safe to re-run; re-running upgrades in place. Your plans live in the app's container and aren't touched.

### Options

Pass options after `bash -s --`:

| Option | Effect |
|---|---|
| `--no-launch` | Install without opening the app |
| `--dir PATH` | Install into a specific folder, e.g. `--dir "$HOME/Applications"` |
| `--version TAG` | Install a specific release, e.g. `--version yearos-v1.0.0`; `latest` finds the newest one |
| `--uninstall` | Remove the app (your data in `~/Library/Containers` is kept) |
| `--quiet` | Print only errors and the result line |

```sh
curl -fsSL https://github.com/WGLewis0721/Graymattertechllc-/releases/latest/download/install.sh | bash -s -- --no-launch
curl -fsSL https://github.com/WGLewis0721/Graymattertechllc-/releases/latest/download/install.sh | bash -s -- --uninstall
```

## For agents

- **Success check:** the last line of output is machine-readable. Check it rather than parsing the rest:
  ```
  YEAROS_INSTALL_RESULT status=ok version=1.0.0 path=/Applications/YearOS.app
  YEAROS_INSTALL_RESULT status=error reason=…
  ```
  The exit code is 0 on success and 1 on failure.
- **Release metadata:** every release includes `yearos-release.json` at `https://github.com/WGLewis0721/Graymattertechllc-/releases/latest/download/yearos-release.json`. It holds the version, download URL, SHA-256, size, minimum macOS version, architectures and the install and uninstall commands.
- **Changing the app after installing it:** see `AGENTS.md` and `CUSTOMIZE.md`. Look-and-feel changes are theme files and need no rebuild. Code changes need Xcode 16 or later: build with `xcodebuild -project yearos/YearOS.xcodeproj -scheme YearOS -configuration Release build`, then copy the built app into `/Applications`.

## Manual install

1. Download `YearOS-macOS.zip` from the [latest release](https://github.com/WGLewis0721/Graymattertechllc-/releases/latest), unzip it and drag **YearOS** into Applications.
2. Because the build isn't notarized, macOS blocks the first launch. Go to **System Settings → Privacy & Security**, click **Open Anyway** next to YearOS, then confirm.

## Publishing a new release (maintainers)

Publish a GitHub release whose tag starts with `yearos-v`, either:
- on GitHub: **Releases → Draft a new release**, type the tag (for example `yearos-v1.0.1`), pick the branch, then **Publish release**
- or from a terminal: `gh release create yearos-v1.0.1 --target main --title "YearOS 1.0.1" --notes ""`

Publishing triggers `.github/workflows/yearos-release.yml` (you can also run it by hand with a tag name). The workflow:
1. runs the core tests
2. builds the universal Release app, with the tag's version number as the app version
3. publishes the zip, its checksum, the installer and `yearos-release.json` as a GitHub Release
4. installs the release with the one-liner on a fresh macOS runner, launches the app, takes screenshots and uninstalls it, to prove the release works

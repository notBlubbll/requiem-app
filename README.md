# Requiem

An unofficial Discord client written in Rust, rendered with Skia.

> **Status: unmaintained.** I stopped working on Requiem when Discord announced its own Rust rewrite. It may not work with the current Discord API, and I won't be fixing it.

> **Disclaimer:** Requiem is an independent project. It is not affiliated with, endorsed by, or sponsored by Discord. Third-party clients can violate Discord's Terms of Service, and using one is at your own risk.

> [!NOTE]
> **This fork runs against Spacebar.** It ships a built-in Spacebar instance, token sign-in, and the wire/build fixes needed for Spacebar-compatible servers. See [BUILDING.md](BUILDING.md) for the Windows build chain and [SPACEBAR.md](SPACEBAR.md) for the Spacebar changes, verified state and known issues.

<p align="center">
  <img src="assets/screenshots/chat.png" alt="Requiem showing a server channel with threads, embeds and the member list" width="32%">
  <img src="assets/screenshots/profile.png" alt="Requiem showing a user profile modal with roles, connections and widgets" width="32%">
  <img src="assets/screenshots/settings.png" alt="Requiem showing the profile settings page with a live preview" width="32%">
</p>

## Overview

Requiem set out to be a fast, lightweight and customizable alternative to the official Discord client, which was built on Electron. I wanted it to look indistinguishable from the official client while running much faster, and I figured a custom rendering engine on top of Skia was the way to get there.

Then Discord announced Phoenix, its own Rust-based client. It fulfills the goals I had for Requiem, and does it far better than I could have, so I stopped working on this and didn't plan to publish the code. After several people asked to see it, I decided to make the source available for others to explore and learn from, within the terms of the license below.

## AI Assistance

I designed and wrote most of this myself. AI helped with some of the complicated parts, such as getting the network fingerprinting right. I also planned a full rewrite before releasing it officially. That rewrite never happened, so some of the code here is written with AI assistance. I'm aware this is something that would leave a sour taste in people's mouths if not disclosed, so I'm making that clear here.

## Anti Abuse

When building this project, a lot of care went into not tripping Discord's anti-abuse systems:

- The HTTP/3 client (`requiem-h3`) follows Chromium's QUIC handshake and HTTP/3 settings, and the TCP connections use the same BoringSSL stack.
- `cargo requiem fingerprint` compares the client's TLS fingerprint against an echo service.
- Requests send the web client's build number in `X-Super-Properties`, and icons, fonts and other assets come from Discord's own CDN.

None of this is a guarantee. Requiem is still an unofficial client, Discord can ban accounts that use one. Use it at your own risk.

## TSX Experiment

The `feat/tsx-ui` branch holds an unfinished experiment: writing the UI as React-like TSX instead of Rust builder code. The TSX is parsed with Oxc, lowered to an IR and interpreted in Rust against the `requiem-ui` engine, with no JavaScript runtime and no webview. Components run once, and signals update rows in place. On that branch the thread browser and the message list are rendered from TSX. The new `requiem-tsx` crate holds the compiler, and `TSX_PROGRESS.md` and `TSX_UI_BRIEF.md` there describe what was done, what broke along the way and what was left.

## Architecture

The workspace is split into crates:

| Crate | What it does |
| --- | --- |
| `requiem` | Windows and Linux desktop shell: window, native title bar, settings UI |
| `requiem-core` | Discord client core: networking, gateway, state and shared UI |
| `requiem-ui` | Discord-agnostic UI engine built on winit, Skia, taffy and CSS theming |
| `requiem-css` | Build-time CSS Modules |
| `requiem-icons` | Build-time SVG icon compiler |
| `requiem-i18n` | Fluent-based localization that outputs Discord markdown |
| `requiem-h3` | HTTP/3 client whose handshake follows Chromium's |
| `requiem-db` | Machine-local state in a single SQLite database |
| `requiem-emoji` | File format for downloadable emoji packs |
| `requiem-assets`, `requiem-asset-build`, `requiem-asset-store` | Finding, extracting, building and caching assets derived from Discord's web client |
| `requiem-plugin`, `requiem-plugin-api`, `requiem-plugin-host` | Experimental sandboxed WebAssembly plugin system |
| `requiem-update`, `requiem-updater`, `requiem-update-server` | Signed auto-updates: verification, client side and server side |
| `tools/requiem` | Dev CLI, run as `cargo requiem` |

## Building

Building is not supported, and I can't promise it still works. If you want to try, use the dev CLI, which is a `cargo` alias:

```sh
cargo requiem doctor
cargo requiem build
cargo requiem run
```

- `doctor` reports what is missing from your build environment.
- `build`, `run` and `test` set up the Windows toolchain for you (MSVC paths, `link.exe` ahead of Git's, `FFMPEG_DIR`) and fetch the Steinberg ASIO SDK into `vendor/ASIOSDK` if it is missing.
- The Rust toolchain version is pinned in `rust-toolchain.toml`.
- The TLS stack (BoringSSL) is built with CMake, Ninja and NASM. `.cargo/config.toml` selects Ninja, which needs the MSVC compiler on `PATH`. `cargo requiem` provides that, but the very first compile of the CLI does not, so run it once from an x64 Native Tools command prompt.
- Icons, fonts and other assets are not in the repo. They are fetched from Discord's CDN according to `assets/manifest.json`.
- Skia comes from prebuilt binaries that `.cargo/config.toml` points at on GitHub. If those are gone, the build will fail.

The CLI documents the rest, including assets, plugins and releases, in [`tools/requiem/README.md`](tools/requiem/README.md).

## License

Requiem is source-available, not open source. You may read, build, and modify it for your own private, non-commercial use. You may not redistribute it, publish forks or builds, or use it commercially. See the [LICENSE](LICENSE) file for the full terms.

If you want to pick up or continue the project, or need a commercial license, get in touch with me through my [GitHub profile](https://github.com/NurMarvin) for the terms.

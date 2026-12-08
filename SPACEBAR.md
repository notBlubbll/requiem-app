# Running Requiem against Spacebar

This fork makes [Requiem](https://github.com/requiem-client/Requiem) work with
Spacebar-compatible servers. It was built and tested against
`rory.server.spacebar.chat` (the public Spacebar instance) on Windows.

Requiem already had a custom-instance layer (API / gateway / CDN overrides);
this fork turns it on by default for Spacebar, adds token sign-in, and fixes the
places where Spacebar's payloads differ from Discord's.

## Verified state (2026-12-08)

* Gateway connects with the plain JSON stack, HELLO and IDENTIFY succeed.
* READY parses: **7 guilds, 16 private channels (all DMs)**, guild channels,
  roles, emojis, members and read state are accepted.
* Guild icons, avatars and banners load from `cdn.rory.server.spacebar.chat`.
* The client renders the guild rail, channel list, message history and composer
  with no panics in the log.
* Sign-in works through the normal login form (username + password) or through
  `REQUIEM_TOKEN` (an account token, handy for testing).

Not verified yet: sending messages, voice, captcha, search, threads, and the
update checker. Discord-only endpoints may answer 404 on some instances.

## What this fork changes

| File | Change |
| --- | --- |
| `crates/requiem-core/src/instances.rs` | Built-in **Spacebar** instance (`rory.server.spacebar.chat`), selected on a fresh profile; API/gateway/CDN derived from the base URL. `REQUIEM_INSTANCE_BASE` / `REQUIEM_INSTANCE_NAME` override it. |
| `crates/requiem/src/main.rs` | `REQUIEM_TOKEN` signs in directly with an account token. |
| `crates/requiem-core/src/models/{mod,channel,guild}.rs`, `state/action.rs` | Null-tolerant wire models. Spacebar sends `null` for counters and booleans that Discord omits (`message_count`, `total_message_sent`, `permission_overwrites`, thread metadata, guild `features`, ...). `#[serde(default)]` alone does not accept an explicit `null`; a `null_to_default` helper does. Without this, guilds and channels are skipped. |
| `rust-toolchain.toml` | Rust **1.99.0**. The code uses `Option::map_or_default` / `Result::map_or_default`, which are unstable on the upstream pin (1.97.1). |
| `crates/requiem-db/src/lib.rs` | Replaced `Result::map_or_default` with `map(...).unwrap_or_default()` (harmless on 1.99, needed on 1.97). |
| `crates/requiem-ui/src/perf.rs`, `crates/requiem-core/src/voice/audio.rs`, `crates/requiem/src/{notifications,uninstall_entry}.rs` | Removed `const` from runtime functions (Win32 calls, ASIO enumeration, path formatting). They cannot be `const fn`. |
| `vendor/ffmpeg-sys-next`, `Cargo.toml` | Vendored `ffmpeg-sys-next` 9.0.0 with the missing `CUarray` / `CUDA_ARRAY3D_DESCRIPTOR` typedefs. FFmpeg 9's `hwcontext_cuda.h` references them; upstream's wrapper stubs only `CUcontext`/`CUstream`, so bindgen fails without a CUDA toolkit. |
| `build-spacebar.ps1`, `run-spacebar.bat` | Reproducible build and run scripts (see below). |

## Build

Requirements:

* Windows with Visual Studio 2022 **C++ build tools** + Windows SDK.
* Rust 1.99.0 — `rustup` installs it from `rust-toolchain.toml`.
* CMake and Ninja (BoringSSL, Skia, Opus).
* **FFmpeg 9.0.x shared** build (Gyan, `ffmpeg-9.0.2-full_build-shared`:
  `https://github.com/GyanD/codexffmpeg/releases/download/9.0.2/ffmpeg-9.0.2-full_build-shared.zip`),
  with `include/`, `lib/` and `bin/`. Set `FFMPEG_DIR` to its root.
* Steinberg ASIO SDK in `vendor/ASIOSDK` (not committed — proprietary).
  `cargo requiem asio` fetches it, or unpack
  `ASIO-SDK_2.3.4_2025-10-15.zip` there.

Then:

```powershell
$env:FFMPEG_DIR = "C:\path\to\ffmpeg-9.0.2-full_build-shared"
.\build-spacebar.ps1
.\run-spacebar.bat
```

The first build compiles ~1000 crates and takes a while. Skia comes from
`requiem-client/skia-binaries` (the URL is in `.cargo/config.toml`).

### Why not plain `cargo build`?

On the machine this fork was developed on, **Panda Dome silently removes the
executable that `lld-link.exe` produces**: rustc reports the artifact, cargo
exits 0, and the file is gone. The same link with MSVC `link.exe` survives.
`build-spacebar.ps1` therefore:

1. runs `cargo build -p requiem -v` (libraries and the bin),
2. reads the last rustc command for `main.rs` from the verbose log,
3. replays it with `-C linker=link.exe` and `-C strip=none` into `dist/`,
4. copies the FFmpeg DLLs next to the exe.

If your machine has no such AV, plain `cargo build -p requiem` is enough; the
script is still a convenient one-command build.

## Run

* `run-spacebar.bat` starts `dist\requiem.exe` with a local profile
  (`.requiem-data`) and log (`requiem.log`).
* The **Spacebar** entry is selected by default. Add other instances in the
  login screen's instance picker.
* Token sign-in: `REQUIEM_TOKEN=<account token> run-spacebar.bat`, or use the
  normal login form.
* Change the built-in instance at run/build time with
  `REQUIEM_INSTANCE_BASE` (bare host, e.g. `chat.example.com`) and
  `REQUIEM_INSTANCE_NAME`.
* `REQUIEM_DATA_DIR` and `REQUIEM_LOG_FILE` relocate the profile and log.

## Known issues

* **Guild rail order:** Requiem follows `user_settings.guild_folders` from
  READY. Spacebar sends `guild_positions: []` and its folder list in the
  opposite order to the Spacebar web client, so the rail can look reversed.
  This is server data, not a rendering bug; a per-instance reversal would be
  the fix if an instance is consistently wrong.
* Some `ChannelOverrideWire` entries are skipped because Spacebar writes
  `mute_config.end_time` as an integer while Discord writes a string. The
  channel mute override is lost, but the channel and guild still load.
* The login field is labelled “Email or phone number”; Spacebar accepts the
  account **username** there too.
* Voice, captcha, search, threads and the updater were not exercised.

## License

Requiem is GPL-3.0 (see `LICENSE`). This fork keeps that license. It is not
affiliated with or endorsed by Discord, Spacebar, or Requiem's author.
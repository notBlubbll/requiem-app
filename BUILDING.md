# Building Requiem on Windows

This is the build chain used by this fork. It builds the full `requiem` binary
against a Spacebar-compatible server; the Spacebar-specific changes are listed
in [SPACEBAR.md](SPACEBAR.md).

## Prerequisites

| Tool | Notes |
| --- | --- |
| Visual Studio 2022 **Build Tools** | “Desktop development with C++”; provides `vcvars64.bat`, `link.exe`, the Windows SDK. |
| Rust 1.99.0 | `rust-toolchain.toml` pins it; `rustup` installs it on first `cargo` run. |
| CMake + Ninja | BoringSSL (`btls-sys`), Skia, Opus and the tree-sitter parsers build through them. |
| NASM | BoringSSL assembly (`.cargo/config.toml` points CMake at the MSVC toolchain). |
| FFmpeg **9.0.x shared** | Gyan build: [ffmpeg-9.0.2-full_build-shared.zip](https://github.com/GyanD/codexffmpeg/releases/download/9.0.2/ffmpeg-9.0.2-full_build-shared.zip). Needs `include/`, `lib/` and `bin/`. Set `FFMPEG_DIR` to its root. |
| Steinberg ASIO SDK | `vendor/ASIOSDK` (not committed). Fetch with `cargo requiem asio`. |
| Skia | Downloaded automatically from `requiem-client/skia-binaries` (see `.cargo/config.toml`). |

Put `cmake`, `ninja` and `nasm` on `PATH` (Scoop: `scoop install cmake ninja nasm`).
FFmpeg: `scoop install ffmpeg-shared` also works, but it may install a newer
minor version whose headers add enum values `ffmpeg-next` does not know; 9.0.x
is the tested line.

## One-time setup

```powershell
# 1. ASIO SDK -> vendor/ASIOSDK (the CLI also downloads it on first build)
cargo requiem asio

# 2. FFmpeg 9.0.x shared build
#    unzip it somewhere and point FFMPEG_DIR at the folder containing include/lib/bin
$env:FFMPEG_DIR = "C:\path\to\ffmpeg-9.0.2-full_build-shared"
```

## Build

```powershell
$env:FFMPEG_DIR = "C:\path\to\ffmpeg-9.0.2-full_build-shared"
.\build-spacebar.ps1
```

The script:

1. loads the MSVC environment,
2. runs `cargo build -p requiem -v` with `FFMPEG_DIR`, debug info and incremental
   compilation off,
3. reads the recorded `rustc` command for `crates/requiem/src/main.rs`,
4. replays only that link with **`link.exe`** and `-C strip=none`, writing
   `dist\requiem.exe`,
5. copies the FFmpeg DLLs next to the exe.

The first build compiles roughly a thousand crates and takes a while. Later
builds only recompile what changed (the script touches `main.rs` so the bin is
always relinked).

Optional parameters:

```powershell
.\build-spacebar.ps1 -TargetDir D:\requiem-target -DistDir .\dist -FfmpegDir "C:\ffmpeg"
```

`dist/` and `target/` are ignored by git.

## Why the extra link step?

On the development machine, **Panda Dome silently removes executables produced
by `lld-link.exe`**: `rustc` reports the artifact and exits 0, `cargo` says
“Finished”, and the file is gone. The same link with the stock MSVC `link.exe`
survives. The script therefore uses Cargo for everything (it uses `lld-link`
internally) and then relinks the final binary with `link.exe`.

If your machine is not affected, plain `cargo build -p requiem` also works; set
`FFMPEG_DIR` and use the MSVC environment first.

## Run

```powershell
.\run-spacebar.bat
# or, with an account token:
.\run-spacebar.bat <token>
```

The built-in Spacebar instance is selected on a fresh profile. See
[SPACEBAR.md](SPACEBAR.md) for instance overrides, token login, profiles and
logs.

## Troubleshooting

* **`hwcontext_cuda.h: unknown type name 'CUarray'`** — you are not using the
  vendored `ffmpeg-sys-next`. Check that `Cargo.toml` has the
  `[patch.crates-io] ffmpeg-sys-next` entry and `vendor/ffmpeg-sys-next`
  exists.
* **`map_or_default` is unstable** — the toolchain is older than 1.99. Run
  `rustup show` in the repo; `rust-toolchain.toml` should select 1.99.0.
* **`vendor/ASIOSDK` is missing** — run `cargo requiem asio`.
* **`error reading compile response from server` / stale sccache** — the global
  Cargo config may set `rustc-wrapper = "sccache"`. The build script clears
  `RUSTC_WRAPPER`; if it persists, run `sccache --stop-server` or remove the
  wrapper from `~/.cargo/config.toml`.
* **The exe vanishes after linking** — the lld-link/AV case above; the script
  handles it by relinking with `link.exe`.
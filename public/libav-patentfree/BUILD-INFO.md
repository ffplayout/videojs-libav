# Patent-Free libav.js Build Information

This document describes the source corresponding to the WASM assets in this
directory. It applies only to the three `libav-*-patentfree-player.*` runtime
files, not to the MIT-licensed TypeScript package or demo application.

## Build inputs

- libav.js Git revision: `2baa971a01bdea4545c1c7e4d42855a33d5b8cc2`
- libav.js runtime version: `6.11.9.0.2`
- FFmpeg release: `9.0.2`
- dav1d release: `1.5.5` (AV1 software decoder; BSD-2-Clause)
- emfiberthreads release: `1.3`
- Emscripten version used: `7.0.1`
- Variant name: `patentfree-player`
- Configuration: [`sources/patentfree-player.config.json`](sources/patentfree-player.config.json)
- Threading: disabled at runtime with `noworker: true` and `nothreads: true`

## Upstream source locations

- libav.js: <https://github.com/Yahweasel/libav.js/tree/2baa971a01bdea4545c1c7e4d42855a33d5b8cc2>
- FFmpeg 9.0.2: <https://ffmpeg.org/releases/ffmpeg-9.0.2.tar.xz>
  - SHA-256: `8c3850283eb25fa026482078a04051e0be17347b09ef81a0849bec15a96e002e`
- dav1d 1.5.5: <https://code.videolan.org/videolan/dav1d/-/tree/1.5.5>
  - Source archive SHA-256: `afc5378daba30eafd11d7b4f0ec863270d7b175f38393a2e1e0ff76f3a45c8b9`
- emfiberthreads 1.3: <https://github.com/Yahweasel/emfiberthreads/tree/v1.3>
  - Source archive SHA-256: `0fe933d7742de3b3213608e0fb087a1ae0d060604d5835f7c9cdfcee0fc8cbcb`

The libav.js source archive includes its FFmpeg and dav1d patch sets. The
project build script selects the WebAssembly-aware archive and symbol tools
in the temporary checkout and passes the pinned dav1d version to Make.

## Build command

From the project root, with Emscripten activated:

```sh
BUILD_MODE=local ./libav/build/build-patentfree-player.sh
```

The resulting ESM loader and non-threaded WASM target are published here as:

- `libav-patentfree-player.mjs`
- `libav-6.11.9.0.2-patentfree-player.wasm.mjs`
- `libav-6.11.9.0.2-patentfree-player.wasm.wasm`

`SOURCES.sha256` records SHA-256 digests for the published runtime files. Run
the verification from this directory:

```sh
sha256sum --check SOURCES.sha256
```

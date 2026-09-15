# Build the patent-free player

`build-patentfree-player.sh` creates the all-in-one, non-threaded libav.js
runtime used by this project. It checks out a pinned libav.js Git revision,
generates the configuration from `../patentfree-player.config.json`, and builds
only the selected non-threaded WASM target. It prefers a local Emscripten
toolchain and retains Docker or Podman as an optional fallback. The Git
revision is required because released libav.js 6.10.9 does not yet contain the
dav1d integration used here.

## Requirements

- Git, Node.js, Make, pkg-config, Meson, Ninja, and an activated Emscripten SDK.
- Alternatively, Docker or Podman; set `BUILD_MODE=container` and
  `CONTAINER_RUNTIME=podman` for Podman.
- Network access for the pinned libav.js checkout and its FFmpeg build input.
- On Linux with SELinux, the script uses Docker/Podman `:Z` volume labels. On
  systems where those labels are unsupported, remove `:Z` from the two mount
  arguments in the script.

## Build

```sh
./libav/build/build-patentfree-player.sh
```

`BUILD_MODE=auto` is the default. It selects `local` when `emcc`, Meson, and
Ninja are in `PATH`, otherwise it selects `container`. To choose explicitly:

```sh
BUILD_MODE=local ./libav/build/build-patentfree-player.sh
BUILD_MODE=container CONTAINER_RUNTIME=podman ./libav/build/build-patentfree-player.sh
```

The generated files are written to `libav/build/output/`, which is ignored by
Git. To use a different directory:

```sh
OUTPUT_DIR=/tmp/libav-player-output ./libav/build/build-patentfree-player.sh
```

The script never overwrites `public/libav-patentfree/`. After inspecting the
three generated files and their printed SHA-256 values, copy them deliberately
into that runtime directory, update `SOURCES.sha256`, `BUILD-INFO.md`, and run
the project checks.

## What it builds

The configuration includes libavformat/libavcodec, Matroska, MOV/MP4, Ogg, FLV,
and AVI demuxers; AAC, FLAC, H.264, MPEG-audio, Opus, VP8, VP9, and AV1 parsers
for handing browser-supported streams to WebCodecs; and VP9, AV1 via dav1d,
FLAC, and PCM decoders. It deliberately omits software decoders for Theora,
Vorbis, VP8, Opus, H.264, HEVC, AAC, and MPEG audio.

The temporary source checkout is deleted after the build. The container image
is retained as `videojs-libav-build:c05a676-dav1d`; remove it manually if no
longer needed.

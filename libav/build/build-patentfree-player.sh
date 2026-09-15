#!/usr/bin/env bash
# Build the pinned all-in-one libav.js player into libav/build/output.
# Uses a local Emscripten toolchain when available, with a container fallback.
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_dir=$(cd -- "$script_dir/../.." && pwd)
output_dir=${OUTPUT_DIR:-"$script_dir/output"}
work_dir=$(mktemp -d "${TMPDIR:-/tmp}/videojs-libav-build.XXXXXX")
build_mode=${BUILD_MODE:-auto}
container_runtime=${CONTAINER_RUNTIME:-docker}
revision=c05a676d16c1068cce6115594858c50a7ecad4b8
image=videojs-libav-build:c05a676-dav1d

cleanup() {
  rm -rf "$work_dir"
}
trap cleanup EXIT

command -v git >/dev/null || { echo 'git is required' >&2; exit 1; }
command -v node >/dev/null || { echo 'Node.js is required' >&2; exit 1; }

if [ "$build_mode" = auto ]; then
  if command -v emcc >/dev/null && command -v meson >/dev/null && command -v ninja >/dev/null; then
    build_mode=local
  else
    build_mode=container
  fi
fi

if [ "$build_mode" != local ] && [ "$build_mode" != container ]; then
  echo 'BUILD_MODE must be auto, local, or container' >&2
  exit 64
fi

if [ "$build_mode" = local ]; then
  for command in emcc emconfigure emmake emnm emranlib meson ninja pkg-config make; do
    command -v "$command" >/dev/null || { echo "$command is required for a local build" >&2; exit 1; }
  done
else
  command -v "$container_runtime" >/dev/null || { echo "$container_runtime is required" >&2; exit 1; }
fi

git clone --filter=blob:none https://github.com/Yahweasel/libav.js.git "$work_dir/libav.js"
git -C "$work_dir/libav.js" checkout "$revision"
cp "$repo_dir/libav/patentfree-player.config.json" "$work_dir/libav.js/patentfree-player.config.json"

(
  cd "$work_dir/libav.js/configs"
  node mkconfig.js patentfree-player "$(tr -d '\n ' < ../patentfree-player.config.json)"
)

# FFmpeg's configure defaults to host `nm`; the current Emscripten image needs
# its WebAssembly-aware equivalent. This change exists only in the temporary
# checkout and is not a patch to libav.js.
sed -i 's/--ranlib=emranlib/--ranlib=emranlib --nm=emnm/g' "$work_dir/libav.js/mk/ffmpeg.mk"

mkdir -p "$output_dir"
if [ "$build_mode" = local ]; then
  (
    cd "$work_dir/libav.js"
    make -j2 \
      dist/libav-patentfree-player.mjs \
      dist/libav-6.10.9.0-patentfree-player.wasm.mjs
    cp dist/libav-patentfree-player.mjs "$output_dir/"
    cp dist/libav-6.10.9.0-patentfree-player.wasm.mjs "$output_dir/"
    cp dist/libav-6.10.9.0-patentfree-player.wasm.wasm "$output_dir/"
  )
else
  # dav1d uses Meson and Ninja. Install both in the disposable build image
  # until upstream's development Dockerfile includes them itself.
  sed -i 's|FROM emscripten/emsdk|FROM docker.io/emscripten/emsdk|' \
    "$work_dir/libav.js/Dockerfile.development"
  sed -i 's/apt-get install -y pkg-config/apt-get install -y pkg-config meson ninja-build/' \
    "$work_dir/libav.js/Dockerfile.development"

  "$container_runtime" build --tag "$image" --file "$work_dir/libav.js/Dockerfile.development" "$work_dir/libav.js"
  "$container_runtime" run --rm \
    -v "$work_dir/libav.js:/src:Z" \
    -v "$output_dir:/out:Z" \
    -w /src "$image" sh -lc '
      make -j2 \
        dist/libav-patentfree-player.mjs \
        dist/libav-6.10.9.0-patentfree-player.wasm.mjs
      cp dist/libav-patentfree-player.mjs /out/
      cp dist/libav-6.10.9.0-patentfree-player.wasm.mjs /out/
      cp dist/libav-6.10.9.0-patentfree-player.wasm.wasm /out/
    '
fi

sha256sum "$output_dir"/*patentfree-player*.mjs "$output_dir"/*.wasm
echo "Built libav.js c05a676 (runtime version 6.10.9.0) with dav1d via $build_mode mode into $output_dir"

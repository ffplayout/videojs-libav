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
revision=2baa971a01bdea4545c1c7e4d42855a33d5b8cc2
dav1d_version=1.5.5
image=videojs-libav-build:2baa971-dav1d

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
  for command in emcc emar emconfigure emmake emnm emranlib meson ninja pkg-config make; do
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

# Use Emscripten's archive and symbol tools for the WebAssembly object files.
sed 's/--ranlib=emranlib/--ar=emar --ranlib=emranlib --nm=emnm/g' \
  "$work_dir/libav.js/mk/ffmpeg.mk" > "$work_dir/ffmpeg.mk"
mv "$work_dir/ffmpeg.mk" "$work_dir/libav.js/mk/ffmpeg.mk"

mkdir -p "$output_dir"
if [ "$build_mode" = local ]; then
  (
    cd "$work_dir/libav.js"
    runtime_version=$(make -s print-version)
    wasm_base="dist/libav-${runtime_version}-patentfree-player.wasm"
    make -j2 DAV1D_VERSION="$dav1d_version" dist/libav-patentfree-player.mjs "$wasm_base.mjs"
    cp dist/libav-patentfree-player.mjs "$wasm_base.mjs" "$wasm_base.wasm" "$output_dir/"
  )
else
  # dav1d uses Meson and Ninja. Install both in the disposable build image
  # until upstream's development Dockerfile includes them itself.
  sed -e 's|FROM emscripten/emsdk|FROM docker.io/emscripten/emsdk|' \
    -e 's/apt-get install -y pkg-config/apt-get install -y pkg-config meson ninja-build/' \
    "$work_dir/libav.js/Dockerfile.development" > "$work_dir/Dockerfile"

  "$container_runtime" build --tag "$image" --file "$work_dir/Dockerfile" "$work_dir/libav.js"
  "$container_runtime" run --rm \
    -v "$work_dir/libav.js:/src:Z" \
    -v "$output_dir:/out:Z" \
    -e DAV1D_VERSION="$dav1d_version" \
    -w /src "$image" sh -lc '
      set -e
      runtime_version=$(make -s print-version)
      wasm_base="dist/libav-${runtime_version}-patentfree-player.wasm"
      make -j2 DAV1D_VERSION="$DAV1D_VERSION" dist/libav-patentfree-player.mjs "$wasm_base.mjs"
      cp dist/libav-patentfree-player.mjs "$wasm_base.mjs" "$wasm_base.wasm" /out/
    '
fi

sha256sum "$output_dir"/*patentfree-player*.mjs "$output_dir"/*.wasm
echo "Built libav.js $revision with dav1d $dav1d_version via $build_mode mode into $output_dir"

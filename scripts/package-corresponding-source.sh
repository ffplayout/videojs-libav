#!/usr/bin/env bash
# Create the complete, versioned source offer for the checked-in libav.js WASM.
# Usage: ./scripts/package-corresponding-source.sh <output-directory> <release-tag>
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <output-directory> <release-tag>" >&2
  exit 64
fi

mkdir -p "$1"
output_dir=$(cd -- "$1" && pwd)
release_tag=$2
project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
libav_revision=2baa971a01bdea4545c1c7e4d42855a33d5b8cc2
ffmpeg_version=9.0.2
ffmpeg_sha256=8c3850283eb25fa026482078a04051e0be17347b09ef81a0849bec15a96e002e
dav1d_version=1.5.5
dav1d_sha256=afc5378daba30eafd11d7b4f0ec863270d7b175f38393a2e1e0ff76f3a45c8b9
emfiberthreads_version=1.3
emfiberthreads_sha256=0fe933d7742de3b3213608e0fb087a1ae0d060604d5835f7c9cdfcee0fc8cbcb
opus_version=1.6.1
opus_sha256=6ffcb593207be92584df15b32466ed64bbec99109f007c82205f0194572411a1
archive_name="videojs-libav-corresponding-source-${release_tag}.tar.xz"
work_dir=$(mktemp -d "${TMPDIR:-/tmp}/videojs-libav-source.XXXXXX")
stage_dir="$work_dir/videojs-libav-corresponding-source-${release_tag}"

cleanup() {
  rm -rf "$work_dir"
}
trap cleanup EXIT

command -v git >/dev/null || { echo 'git is required' >&2; exit 1; }
command -v curl >/dev/null || { echo 'curl is required' >&2; exit 1; }
command -v tar >/dev/null || { echo 'tar is required' >&2; exit 1; }

mkdir -p "$stage_dir/project/libav/build" "$stage_dir/project/public/libav-patentfree" "$stage_dir/upstream"

git clone --filter=blob:none https://github.com/Yahweasel/libav.js.git "$stage_dir/upstream/libav.js"
git -C "$stage_dir/upstream/libav.js" checkout "$libav_revision"
rm -rf "$stage_dir/upstream/libav.js/.git"

curl --fail --silent --show-error --location --retry 3 --output "$work_dir/ffmpeg-${ffmpeg_version}.tar.xz" \
  "https://ffmpeg.org/releases/ffmpeg-${ffmpeg_version}.tar.xz"
echo "$ffmpeg_sha256  $work_dir/ffmpeg-${ffmpeg_version}.tar.xz" | sha256sum --check -
tar --extract --file "$work_dir/ffmpeg-${ffmpeg_version}.tar.xz" --directory "$stage_dir/upstream"

curl --fail --silent --show-error --location --retry 3 --output "$work_dir/dav1d-${dav1d_version}.tar.bz2" \
  "https://code.videolan.org/videolan/dav1d/-/archive/${dav1d_version}/dav1d-${dav1d_version}.tar.bz2"
echo "$dav1d_sha256  $work_dir/dav1d-${dav1d_version}.tar.bz2" | sha256sum --check -
tar --extract --file "$work_dir/dav1d-${dav1d_version}.tar.bz2" --directory "$stage_dir/upstream"

curl --fail --silent --show-error --location --retry 3 --output "$work_dir/emfiberthreads-${emfiberthreads_version}.tar.gz" \
  "https://codeload.github.com/Yahweasel/emfiberthreads/tar.gz/refs/tags/v${emfiberthreads_version}"
echo "$emfiberthreads_sha256  $work_dir/emfiberthreads-${emfiberthreads_version}.tar.gz" | sha256sum --check -
tar --extract --file "$work_dir/emfiberthreads-${emfiberthreads_version}.tar.gz" --directory "$stage_dir/upstream"

curl --fail --silent --show-error --location --retry 3 --output "$work_dir/opus-${opus_version}.tar.gz" \
  "https://downloads.xiph.org/releases/opus/opus-${opus_version}.tar.gz"
echo "$opus_sha256  $work_dir/opus-${opus_version}.tar.gz" | sha256sum --check -
tar --extract --file "$work_dir/opus-${opus_version}.tar.gz" --directory "$stage_dir/upstream"

cp "$project_dir/libav/patentfree-player.config.json" "$stage_dir/project/libav/"
cp "$project_dir/libav/build/build-patentfree-player.sh" "$stage_dir/project/libav/build/"
cp "$project_dir/libav/build/README.md" "$stage_dir/project/libav/build/"
cp "$project_dir/public/libav-patentfree/BUILD-INFO.md" "$stage_dir/project/public/libav-patentfree/"
cp "$project_dir/public/libav-patentfree/NOTICE.md" "$stage_dir/project/public/libav-patentfree/"
cp "$project_dir/public/libav-patentfree/SOURCES.sha256" "$stage_dir/project/public/libav-patentfree/"
cp -R "$project_dir/public/libav-patentfree/licenses" "$stage_dir/project/public/libav-patentfree/licenses"

printf '%s\n' \
  "# Corresponding Source for ${release_tag}" \
  '' \
  'This archive is the corresponding source for the libav.js runtime files' \
  'published with this GitHub release.' \
  '' \
  "- libav.js patent-free player and official WebCodecs variant: ${libav_revision}" \
  "- FFmpeg: ${ffmpeg_version} (SHA-256: ${ffmpeg_sha256})" \
  "- dav1d: ${dav1d_version} (SHA-256: ${dav1d_sha256})" \
  "- emfiberthreads: ${emfiberthreads_version} (SHA-256: ${emfiberthreads_sha256})" \
  "- libopus: ${opus_version} (SHA-256: ${opus_sha256})" \
  '- The included libav.js webcodecs configuration corresponds to libav/.' \
  '- Project-specific build input: project/libav/patentfree-player.config.json' \
  '- Project-specific build script: project/libav/build/build-patentfree-player.sh' \
  '' \
  'To reproduce the custom runtime, inspect project/libav/build/README.md, change' \
  'into project/, then run ./libav/build/build-patentfree-player.sh. The official' \
  'WebCodecs runtime is configured by upstream/libav.js/configs/configs/webcodecs/.' \
  > "$stage_dir/README.md"

tar --create --xz --file "$output_dir/$archive_name" --directory "$work_dir" "$(basename "$stage_dir")"
sha256sum "$output_dir/$archive_name" > "$output_dir/${archive_name}.sha256"
printf '%s\n' "$output_dir/$archive_name"

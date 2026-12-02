# Third-Party Notices and Corresponding Source

The patent-free libav.js runtime files in this directory include code from
FFmpeg, libav.js, dav1d, and emfiberthreads. They are not covered by this repository's MIT
license.

FFmpeg is licensed under the GNU Lesser General Public License, version 2.1 or
later. A copy of LGPL-2.1 is provided at
[`licenses/COPYING.LGPLv2.1`](licenses/COPYING.LGPLv2.1).

dav1d is licensed under BSD-2-Clause. Its license text is provided at
[`licenses/dav1d-BSD-2-Clause.txt`](licenses/dav1d-BSD-2-Clause.txt).

`libavjs-webcodecs-bridge.mjs` is separately licensed under ISC; its required
copyright and permission notice is preserved in that file's header.

Before publication, the matching GitHub Release draft receives a versioned
`videojs-libav-runtime-<tag>.tar.xz` binary runtime archive and a
`videojs-libav-corresponding-source-<tag>.tar.xz` source archive, each with a
SHA-256 checksum. The source archive is the corresponding-source offer for both
runtime directories; it contains the exact upstream source trees, project build
input, build script, notices and runtime checksums. Keep each published release
and its assets available for at least three years.

The archive uses these pinned upstream inputs:

- Both libav.js variants: <https://github.com/Yahweasel/libav.js/tree/2baa971a01bdea4545c1c7e4d42855a33d5b8cc2>
- <https://ffmpeg.org/releases/ffmpeg-9.0.2.tar.xz>
- <https://code.videolan.org/videolan/dav1d/-/tree/1.5.5>
- <https://github.com/Yahweasel/emfiberthreads/tree/v1.3>
- [`sources/patentfree-player.config.json`](sources/patentfree-player.config.json)
- [`BUILD-INFO.md`](BUILD-INFO.md)

The libav.js source contains its build scripts and FFmpeg patch set. FFmpeg 9.0.2
is the unmodified upstream release. dav1d is used for AV1 software decoding
and is distributed under BSD-2-Clause. The build information records the pinned
source revisions; verify published runtime artifacts with
[`SOURCES.sha256`](SOURCES.sha256).

For the FFmpeg project's licensing guidance, see
<https://ffmpeg.org/legal.html>.

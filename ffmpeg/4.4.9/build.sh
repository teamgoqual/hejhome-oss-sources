#!/usr/bin/env bash
# Rebuild the FFmpeg 4.4.9 shared libraries shipped in the Hejhome Android app.
#
# Usage
#   ./build.sh <arm64-v8a|armeabi-v7a> [--jobs N]
#
# Requirements
#   - Android NDK 27.0.12077973 (set ANDROID_NDK_HOME, or ANDROID_HOME/ndk/27.0.12077973)
#   - macOS or Linux, make, python3 not required
#
# Output
#   out/<abi>/lib{avcodec,avformat,avutil,avfilter,swresample,swscale}.so
#   Compare with SHA256SUMS: the build is reproducible byte for byte.
#
# The source is the unmodified official release tarball (source/ffmpeg-4.4.9.tar.xz,
# https://ffmpeg.org/releases/ffmpeg-4.4.9.tar.xz). No patches are applied.
set -euo pipefail

FFMPEG_VERSION=4.4.9
FFMPEG_TARBALL_SHA256=c85dc1f9f35c34bcd1bbba3fdbb44ece296e13769f822534b28b7b1c7be302a1
NDK_VERSION=27.0.12077973

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ABI="${1:-}"; shift || true
case "$ABI" in arm64-v8a|armeabi-v7a) ;; *) echo "usage: $0 <arm64-v8a|armeabi-v7a> [--jobs N]" >&2; exit 2;; esac
JOBS="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)"
[ "${1:-}" = "--jobs" ] && JOBS="$2"

NDK="${ANDROID_NDK_HOME:-}"
[ -z "$NDK" ] && [ -n "${ANDROID_HOME:-}" ] && NDK="$ANDROID_HOME/ndk/$NDK_VERSION"
[ -z "$NDK" ] && NDK="$HOME/Library/Android/sdk/ndk/$NDK_VERSION"
REV="$(sed -n 's/^Pkg.Revision *= *//p' "$NDK/source.properties" 2>/dev/null || true)"
[ "$REV" = "$NDK_VERSION" ] || { echo "Android NDK $NDK_VERSION required (found '${REV:-none}' at $NDK)" >&2; exit 1; }
case "$(uname -s)" in Darwin) HOST=darwin-x86_64;; Linux) HOST=linux-x86_64;; *) echo "unsupported host" >&2; exit 1;; esac

TARBALL="$HERE/source/ffmpeg-$FFMPEG_VERSION.tar.xz"
if command -v sha256sum >/dev/null; then GOT="$(sha256sum "$TARBALL" | cut -d' ' -f1)"; else GOT="$(shasum -a 256 "$TARBALL" | cut -d' ' -f1)"; fi
[ "$GOT" = "$FFMPEG_TARBALL_SHA256" ] || { echo "tarball sha256 mismatch: $GOT" >&2; exit 1; }

WORK="$(mktemp -d "${TMPDIR:-/tmp}/ffmpeg-build.XXXXXX")"
SRC="$WORK/ffmpeg-$FFMPEG_VERSION-$ABI"
mkdir -p "$SRC"
tar -xJf "$TARBALL" -C "$SRC" --strip-components=1

ARGS=()
while IFS= read -r a; do [ -n "$a" ] && ARGS+=("$a"); done < "$HERE/configure-args/$ABI.txt"

# Tools are found via PATH so that no build-machine path ends up in the binaries.
export PATH="$NDK/toolchains/llvm/prebuilt/$HOST/bin:$PATH" LC_ALL=C TZ=UTC
unset CFLAGS CPPFLAGS LDFLAGS CC CXX AR NM RANLIB STRIP
cd "$SRC"
./configure "${ARGS[@]}" > "$WORK/configure.log" 2>&1 || { tail -30 "$WORK/configure.log" >&2; exit 1; }
grep -q 'License: LGPL version 2.1 or later' "$WORK/configure.log" || { echo "license is not LGPL 2.1+" >&2; exit 1; }
make -j"$JOBS" > "$WORK/make.log" 2>&1 || { tail -40 "$WORK/make.log" >&2; exit 1; }
make install > "$WORK/install.log" 2>&1   # install strips the .so files with llvm-strip

DEST="$HERE/out/$ABI"; rm -rf "$DEST"; mkdir -p "$DEST"
for l in libavcodec libavformat libavutil libavfilter libswresample libswscale; do
  cp -L "android/lib/$l.so" "$DEST/$l.so"
done
rm -rf "$WORK"
echo "OK $ABI -> $DEST"
cd "$HERE" && grep " out/$ABI/" SHA256SUMS | (command -v sha256sum >/dev/null && sha256sum -c - || shasum -a 256 -c -)

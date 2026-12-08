# FFmpeg 4.4.9 for the Hejhome Android app

The Hejhome Android app ships these FFmpeg shared libraries for `arm64-v8a` and
`armeabi-v7a`:

`libavcodec.so`, `libavformat.so`, `libavutil.so`, `libavfilter.so`,
`libswresample.so`, `libswscale.so`

FFmpeg is licensed under the GNU Lesser General Public License version 2.1 or later
([COPYING.LGPLv2.1](COPYING.LGPLv2.1)). The build uses no GPL or nonfree components.

## Source

- [`source/ffmpeg-4.4.9.tar.xz`](source/ffmpeg-4.4.9.tar.xz) is the official release
  tarball, unmodified: https://ffmpeg.org/releases/ffmpeg-4.4.9.tar.xz
- Git tag: `n4.4.9` at https://git.ffmpeg.org/ffmpeg.git
- No patches are applied.

## Build

[`configure-args/<abi>.txt`](configure-args) holds the exact `./configure`
arguments, one per line. [`build.sh`](build.sh) builds from the tarball with
Android NDK 27.0.12077973:

```sh
export ANDROID_NDK_HOME=/path/to/android-ndk-27.0.12077973
./build.sh arm64-v8a
./build.sh armeabi-v7a
```

The build is reproducible. The script checks the results against
[`SHA256SUMS`](SHA256SUMS), which are the files shipped in the app.

## Replacing the libraries

The libraries are loaded as separate shared objects (`.so`) from the app's native
library directory. You can modify FFmpeg, rebuild it with the same configure
arguments, and replace these files in the APK, keeping the same file names and
exported symbols.

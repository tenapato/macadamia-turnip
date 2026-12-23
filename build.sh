#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Builds out/macadamia-turnip-<version>.zip: Mesa's Turnip at MESA_COMMIT with patches/*.patch, in the format of libadrenotools.
#   ./build.sh
# Needs git, python3, ninja, bison, flex, pkg-config, zip and unzip. ANDROID_NDK=<folder>: an NDK r29, else it is downloaded into work/.
set -euo pipefail
cd -- "$(dirname -- "$0")"
root=$PWD work=$PWD/work out=$PWD/out
version=$(<VERSION) mesa=$(<MESA_COMMIT)
zip=$out/macadamia-turnip-$version.zip
case $(uname -s) in
    Darwin) host=darwin sha1=03d29fbb57e3c05a7d53597dd011d856c1456a4f; sum() { shasum "$@"; }
            command -v brew > /dev/null && PATH="$(brew --prefix bison)/bin:$(brew --prefix flex)/bin:$PATH" ;;   # the system's bison is too old
    Linux)  host=linux sha1=87e2bb7e9be5d6a1c6cdf5ec40dd4e0c6d07c30b; sum() { sha1sum "$@"; } ;;
    *) echo "build.sh: needs macOS or Linux" >&2; exit 1 ;;
esac
mkdir -p "$work" "$out"

ndk=${ANDROID_NDK:-$work/android-ndk-r29}
if [[ ! -d $ndk/toolchains ]]; then
    [[ -z ${ANDROID_NDK-} ]] || { echo "build.sh: no NDK in $ndk" >&2; exit 1; }
    file=$work/android-ndk-r29-$host.zip
    [[ -f $file ]] || curl -fL --retry 3 -o "$file" "https://dl.google.com/android/repository/android-ndk-r29-$host.zip"
    echo "$sha1  $file" | sum -c - >&2
    unzip -q "$file" -d "$work"
fi
grep -q '^Pkg.Revision = 29\.' "$ndk/source.properties" || { echo "build.sh: $ndk is not NDK r29" >&2; exit 1; }
bin=$ndk/toolchains/llvm/prebuilt/$host-x86_64/bin

if [[ ! -d $work/mesa/.git ]]; then
    git init -q "$work/mesa"
    git -C "$work/mesa" remote add origin https://gitlab.freedesktop.org/mesa/mesa.git
fi
git -C "$work/mesa" cat-file -e "$mesa^{commit}" 2> /dev/null || git -C "$work/mesa" fetch -q --depth 1 origin "$mesa"
git -C "$work/mesa" checkout -qf "$mesa"
git -C "$work/mesa" clean -qfd -- src
for p in patches/*.patch; do git -C "$work/mesa" apply --whitespace=nowarn "$root/$p"; echo "applied $p"; done

[[ -x $work/venv/bin/meson ]] || { python3 -m venv "$work/venv"; "$work/venv/bin/pip" -q --disable-pip-version-check install meson==1.10.0 mako pyyaml packaging; }   # Mesa needs a newer meson than most systems have
PATH="$work/venv/bin:$PATH"
map="'-ffile-prefix-map=$work/=', '-ffile-prefix-map=$ndk/=ndk/'"   # no folder names of this computer in the driver
cat > "$work/cross.ini" <<INI
[binaries]
ar = '$bin/llvm-ar'
c = ['$bin/aarch64-linux-android33-clang', '-O2', $map]
cpp = ['$bin/aarch64-linux-android33-clang++', '-O2', $map, '-fno-exceptions', '-fno-unwind-tables', '-fno-asynchronous-unwind-tables']
c_ld = 'lld'
cpp_ld = 'lld'
strip = '$bin/llvm-strip'
pkg-config = ['/usr/bin/env', 'PKG_CONFIG_LIBDIR=/nonexistent', '$(command -v pkg-config)']
[built-in options]
cpp_link_args = ['-static-libstdc++', '-Wl,-z,max-page-size=16384']
[host_machine]
system = 'android'
cpu_family = 'aarch64'
cpu = 'armv8'
endian = 'little'
INI
rm -rf "$work/build" "$work/package"
# android-strict=false: do not hide the extensions that Android 13 does not know.
meson setup "$work/build" "$work/mesa" --cross-file "$work/cross.ini" -Dbuildtype=release -Dplatforms=android -Dplatform-sdk-version=33 -Dandroid-stub=true \
    -Dandroid-strict=false -Dgallium-drivers= -Dvulkan-drivers=freedreno -Dvulkan-beta=true -Dfreedreno-kmds=kgsl -Degl=disabled > "$work/setup.log" 2>&1 ||
    { tail -30 "$work/setup.log" >&2; exit 1; }
ninja -C "$work/build" src/freedreno/vulkan/libvulkan_freedreno.so > "$work/build.log" 2>&1 || { grep -E "error|FAILED" "$work/build.log" | head -20 >&2; exit 1; }

mkdir "$work/package"
"$bin/llvm-strip" -o "$work/package/libvulkan_freedreno.so" "$work/build/src/freedreno/vulkan/libvulkan_freedreno.so"
cat > "$work/package/meta.json" <<JSON
{"schemaVersion": 1, "name": "Macadamia Turnip $version", "description": "Mesa ${mesa:0:7} with fragment shader barycentrics and a second queue", "author": "Mesa, AjncSystem, Macadamia", "packageVersion": "1", "vendor": "Mesa", "driverVersion": "27.0.0-devel", "minApi": 31, "libraryName": "libvulkan_freedreno.so"}
JSON
rm -f "$zip"
(cd "$work/package" && zip -qX "$zip" meta.json libvulkan_freedreno.so)
ls -l "$zip"

# Macadamia Turnip

A Vulkan driver for Qualcomm Adreno made for **PS4 games recompiled to run on Android**. It is [Mesa's Turnip](https://docs.mesa3d.org/drivers/freedreno.html) at a fixed commit plus the patches in [`patches/`](patches), each one change, and every version is in the [changelog](CHANGELOG.md). It is the driver of the PS4 recompiler **Macadamia**, and any other app that loads custom drivers can use it.

PS4 games were written for one AMD chip and use it directly: values read per vertex, long chains of compute work, results the CPU waits for in the same frame. This driver adds what such games need and Turnip does not offer yet.

| Patch | What it does |
|---|---|
| [`0001`](patches/0001-fragment-shader-barycentric.patch) | `VK_KHR_fragment_shader_barycentric`. PS4 shaders can read an input's value at each vertex and interpolate it themselves. With the extension that is direct, with the exact bits; without it a renderer has to imitate it with a geometry shader, which is slow. |
| [`0002`](patches/0002-kgsl-second-queue.patch) | A second graphics queue with its own KGSL context and a higher priority, so that results the game's CPU code waits for do not queue behind the rest of the frame. |

## What it was tested with

It is meant for all of them, but so far **one game on one device** has been tested here: Shadow of the Colossus in Macadamia on an AYN Thor (Snapdragon 8 Gen 2, Adreno 740, Android 13), 14 FPS in front of the Shrine at 1280x720 against 10-11 with the TurnipZ 0.5.0 driver. The authors of the patches used them with the same game on an Odin 3 (Adreno 830). Other games and chips may gain nothing, or break: reports are welcome.

## Use

Download `macadamia-turnip-<version>.zip` from the [releases](../../releases) and choose it in an app that loads custom drivers with [libadrenotools](https://github.com/bylaws/libadrenotools). It is used by that app only and does not replace the system's driver. Android 12 or newer, 64-bit.

## Build

On a Mac or Linux (x86-64) computer with git, python3 (with venv), ninja, bison, flex, glslang, pkg-config, zip and unzip:

```sh
./build.sh        # out/macadamia-turnip-<version>.zip
```

The first run downloads Mesa and the Android NDK r29 (about 1 GB) into `work/`; `NDK_R29=<folder>` uses an NDK r29 you already have.

## Changing it

The driver stays general: a patch adds a feature or makes something faster for every game. What only one game needs belongs in the recompiler's profile of that game, or behind an option that is off by default.

One patch per change, with what it does and who wrote it at its top. Raise `VERSION`, add a section to `CHANGELOG.md`, and push a tag `v<version>`: GitHub builds the driver and makes the release. To move to a newer Mesa, change `MESA_COMMIT`; the build stops when a patch no longer fits.

## Credits and licence

The driver is the work of the Mesa and freedreno developers. Both patches were written by [AjncSystem](https://github.com/AjncSystem/ShadowOfTheColossus-Android) and contributors for ShadowOfTheColossus-Android. Everything here is [MIT](LICENSE), like Mesa. This is not an official Mesa release: please report problems with it here, not to Mesa.

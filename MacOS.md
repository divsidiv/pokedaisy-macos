# PokeDaisy on macOS

A macOS build of PokeDaisy, from the upstream Linux SDL2 frontend. There is no macOS download on pokedaisy.com, so this repo is where the work on one lives.

Built and tested on an Apple Silicon MacBook. Not yet tested on Intel.

## What works

- Compiles from source on macOS using the upstream SDL2 frontend
- Game Boy, GBC and GBA games play, through the mGBA libretro core
- The companion, HUD, quick menu and settings all work
- `ASPECT` to `EXPAND` widescreen works on recognised games, verified on Pokemon Emerald

## What doesn't yet

- The `armGBA` core won't load a ROM on Apple Silicon, so GBA games run through the mGBA core instead. Playback and EXPAND are fine, anything that needs `armGBA` specifically is not.
- No `.app` bundle, no dmg, no signing. It runs from a terminal, and closing that terminal closes the game.
- DS and 3DS games are not built here. Those cores are separate submodules.
- Unrecognised ROM hacks show `N/A` on the rows that need game data, same as on other platforms.
- Not packaged or tested on Intel Macs.

## Build

You need Xcode and Homebrew.

```
brew install cmake sdl2 python3

git clone https://gitlab.com/pokedaisy/pokedaisy.git
cd pokedaisy
git submodule update --init third_party/mgba third_party/armgba third_party/zlib third_party/melonds third_party/rcheevos

cmake -S libretro -B build/gbc -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5
cmake --build build/gbc --target pokedaisy_gbc_libretro

cmake -S linux -B linux/build -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_PREFIX_PATH=$(brew --prefix)
cmake --build linux/build -j4 --target pokedaisy-linux
```

Two things that will trip you up on macOS:

1. The `linux/README.md` submodule list omits `third_party/rcheevos`, and the libretro configure fails without it.
2. `linux/test_host_io.c` won't compile, because `mkdtemp` needs `_DARWIN_C_SOURCE` on macOS. That's the one-line change in this branch. Building `--target pokedaisy-linux` skips the tests in the meantime.

## Run

```
mkdir -p build/cores
cp build/gbc/pokedaisy_gbc_libretro.dylib build/cores/pokedaisy_gbc_libretro.so
cp build/gbc/pokedaisy_gbc_libretro.dylib build/cores/pokedaisy_gba_libretro.so

POCKET_CORE_DIR=$PWD/build/cores ./linux/build/pokedaisy-linux --data ~/PokeDaisyData
```

`POCKET_FULLSCREEN=1` runs it fullscreen, which is what you want if you're using `EXPAND`.

## Next

- Package it as a `.app` with SDL2 bundled inside, so it opens without a terminal
- Get `armGBA` loading ROMs on Apple Silicon
- A dmg and a Homebrew cask

## Credit

Based on PokeDaisy by Lidor Itzhari - https://github.com/lidor30/pokedaisy

PokeDaisy is free software under the GNU GPL v3 with an additional credit term. This fork stays open source under the same licence.

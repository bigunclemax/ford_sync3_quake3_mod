# Quake 3 for Ford SYNC 3

QNX 6.5 / ARMv7 port of ioquake3 (Quake 3 client) for Ford SYNC 3
with native OpenGL ES 2.0, SDL2, touchscreen and gamepad support.

Version: **1.0**

## Requirements

- FMods Tools **3.5** or newer
- **Custom Apps Loader**
- FAT32 USB stick
- Your own copy of **Quake 3** game data (the package includes the free
  1.32 point-release paks, but does **not** include retail `pak0.pk3`)

## Where to copy the game data

Copy `pak0.pk3` from your retail `baseq3` folder into:

```
SyncMyMod/files/game_data/ioquake3/baseq3/
  pak0.pk3
```

`pak1.pk3` .. `pak8.pk3` from the free Quake 3 1.32 point release are
already included in the package under
`SyncMyMod/files/game_data/ioquake3/baseq3/` and installed automatically.
Filenames are matched case-insensitively by the game and installer, but
lowercase `pak*.pk3` is recommended.

Optional: if you own **Quake III: Team Arena**, copy its `missionpack`
folder to:

```
SyncMyMod/files/game_data/ioquake3/missionpack/
  pak0.pk3 ... pak3.pk3
```

You may also copy the whole `baseq3` folder into
`SyncMyMod/files/game_data/ioquake3/` or copy the whole `Quake III Arena`
folder into `SyncMyMod/files/game_data/ioquake3/`; the installer will find
the standard layout. Only `pak*.pk3` and other game files are copied.

## Installation

1. Extract the ZIP.
2. Copy **`DONTINDX.MSA`**, **`README.md`** and the **`SyncMyMod`** folder
   to the **root** of the USB stick.
3. Plug the stick into the SYNC 3 unit and run the usual FMods custom app
   installation.
4. Wait for `Installation completed`.
5. Remove the USB stick and allow the unit to reboot.
6. Start **Quake 3** from the custom apps menu.

The mod installs to `/fs/images/fmods_apps_data/ioquake3/`.
The engine is in the package; your game data is copied from
`SyncMyMod/files/game_data/ioquake3/`.

## Updates and saved data

Updating over an existing installation:

- preserves `home/` completely: `q3config.cfg`, key bindings, demos and
  downloaded/persistent files (`home/baseq3/`, `home/baseq3/demos/`, etc.);
- preserves existing `baseq3/`/`missionpack/` game data if the update
  package does not contain new game files;
- only replaces engine files (`ioquake3`, `Bin/`, launcher scripts,
  `BUILD_INFO.txt`) and updates the launcher app version.

Uninstall removes the installation directory
`/fs/images/fmods_apps_data/ioquake3/`.

## Controls

- Touch screen: tap/tap-drag acts as mouse in menus and UI; in gameplay a
  hamburger button in the top-left corner opens/closes the in-game menu.
- Gamepad in menus: D-pad/left stick = arrows, **A** = Enter/select,
  **B/Back/Start** = Escape/back.
- Gamepad in game (default binds): left stick move/strafe, right stick
  look, **RT** fire, **LT** +button2, **A** jump, **B** crouch/down,
  **X/Y** prev/next weapon, **LB** run/walk, **RB** centerview,
  **D-pad** move/weapons.

The default config is in the package at `defaults/q3config.cfg` and is copied
to `home/baseq3/q3config.cfg` on a clean install only.

## Input / HID

`run_ioquake3.sh` calls `start_hid.sh`. If `my-hid` is not already running,
`start_hid.sh` starts it with the USB HID backend (`devh-usb.so`). If
`my-hid` is already running (for example, started with `devh-bt.so`), it is
left untouched.

## Technical notes

- Renderer: ioquake3 `renderergl2` with native OpenGL ES 2.0
  (PowerVR SGX 544MP), no gl4es.
- Native resolution 800x480, vsync enabled.
- Audio device: `MCBSP @ 49026000 d1` (SDL audio).
- Shader binary cache is stored under `home/baseq3/shadercache/` and
  reused on subsequent launches.
- `home` is persistent (`/fs/images/fmods_apps_data/ioquake3/home/`), so
  settings survive reboots and updates.
- A Quake 3 splash image is shown while GLSL shaders are compiled on
  first launch; `seta com_introplayed 1` skips the intro movie (the id
  logo is still shown).
- ioquake3 is licensed under the GNU General Public License v2.

## Package contents

```
DONTINDX.MSA
README.md
SyncMyMod/
  autoinstall.sh
  app/
    ioquake3.qml
    Icon_active.png
    Icon_activepressed.png
    uninstall.sh
    version.txt
  files/
    engine/engine.tar.gz
    game_data/ioquake3/
      baseq3/.gitkeep
      baseq3/pak1.pk3
      ...
      baseq3/pak8.pk3
      missionpack/.gitkeep
```

`engine.tar.gz` contains only the engine runtime: `ioquake3`, `Bin/`,
launcher scripts, default config and `BUILD_INFO.txt`. It does **not**
contain `baseq3/pak*.pk3` or `missionpack` game data.

# Build it yourself

You need [Godot 4.8](https://godotengine.org/download/archive/) (the standard edition, not .NET) with its export templates, and a C++ compiler.

1. Build the C++ half on the system you export for. The game itself runs without it, only much slower in large battles, but the export reports an error when the library for that system is missing from `game/native`.
   - Windows, in an *x64 Native Tools* prompt of Visual Studio: `powershell -ExecutionPolicy Bypass -File native/build.ps1`
   - Linux or macOS: `sh native/build.sh`
2. Import once: `godot --headless --path game --import`. This takes a few minutes and needs about 1 GB of free disk space.
3. Make the folder `build/windows`, `build/linux` or `build/macos`, then export:
   - `godot --headless --path game --export-release Windows ../build/windows/OpenPopulous3D.exe`
   - `godot --headless --path game --export-release Linux ../build/linux/OpenPopulous3D.x86_64`
   - `godot --headless --path game --export-release macOS ../build/macos/OpenPopulous3D.zip`

A finished build can test itself: `OpenPopulous3D -- --smoke-test`. Add `--headless` before the `--` on a machine without a screen. It leaves with code 0 when all is well.

[The workflow](../.github/workflows/build.yml) does the same for all three systems on GitHub.

## Where things are

- `game/launcher.gd`, `updater.gd`, `install.gd`: the first page, new versions, and the check for the original game
- `game/main.gd`: one frame of the world, input, selection, camera
- `game/globe.gd`, `globe.gdshader`: the round land and how it changes shape
- `game/combat.gd`, `native/ArmyKernel.cpp`: fighting and crowds, the script and the fast version of the same rules
- `game/opponent.gd`: the other tribe
- `game/atlas.gd`, `story_director.gd`, `story_script.gd`: the campaign and all its lines
- `game/cinema.gd`, `game/scenes/`: the story scenes
- `game/mix.gd`, `score_director.gd`: sound and music

## Saves

- Windows: `%LOCALAPPDATA%\OpenPopulous3D`. The optional files `looks.cfg` and `rules.cfg` are in `%APPDATA%\OpenPopulous3D`.
- macOS: `~/Library/Application Support/OpenPopulous3D`
- Linux: `~/.local/share/OpenPopulous3D`

## A new version

1. Raise `config/version` in `game/project.godot` and the version fields in `game/export_presets.cfg`, and describe the changes in `docs/RELEASE.md`.
2. Push a tag with the same number, for example `v0.46.0`. The workflow builds, tests and uploads the three packages to a draft release.
3. Publish the draft as the latest release. From then on every launcher offers it.

To try an update without publishing, start `.github/update_feed.py` with a package. The first lines of that file show how.

The launcher asks GitHub for the number of the newest version, and downloads it when the player presses Update. Nothing else goes over the network. There are no accounts and no statistics.

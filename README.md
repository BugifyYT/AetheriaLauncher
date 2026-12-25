# AetheriaLauncher

A customized Minecraft launcher based on [Prism Launcher](https://github.com/PrismLauncher/PrismLauncher).

This project is an independent fork. It is not affiliated with, endorsed by, or an official project of Prism Launcher.

## Get it

From the [releases](https://github.com/BugifyYT/AetheriaLauncher/releases):

- **Windows 10 and 11, 64-bit:** run `AetheriaLauncher-Setup.exe`. It updates an older installation in place; worlds, accounts and settings stay where they are, in `%APPDATA%\PrismLauncher`.
- **Linux, 64-bit:** make `AetheriaLauncher-x86_64.AppImage` executable and run it. It needs glibc 2.35 or newer, which means Ubuntu 22.04, Debian 12, Fedora 36 or anything later. Worlds, accounts and settings are in `~/.local/share/PrismLauncher`.

Mods come only from the modpack. The launcher installs and updates them, and has no way to add others.

## Two kinds of updates

| | The modpack | The launcher |
| --- | --- | --- |
| Where | The big button on Play, and the Modpack page | The bottom of the sidebar, and Settings, Launcher |
| Comes from | `manifest.json` in AetheriaPrivateModpack | The latest release of this repository |
| Code | `launcher/aetheria/Modpack.cpp`, `AetheriaModpackTask.cpp` | `launcher/aetheria/Updater.cpp` |

Neither one interrupts: both are looked up quietly, and wait until you want them.

**Publishing a modpack update:** upload the files and a new `manifest.json` with a new `version`. Launchers download only the files that changed and remove mods that are no longer listed, unless the player altered them.

**Publishing a launcher update:** raise `Launcher_VERSION_*` in `CMakeLists.txt` and `AppVer` in `AetheriaLauncher.iss`, build, and create a release tagged `v<version>` with `AetheriaLauncher-Setup.exe` and `AetheriaLauncher-x86_64.AppImage` attached. The names must end in `Setup.exe` and `.AppImage`; the launcher looks for them.

## How it is put together

It is Prism Launcher underneath: accounts, downloads, Java and starting Minecraft are its proven code. On top is an interface of its own, in `launcher/aetheria`:

- `ui/qml` is the interface, in Qt Quick. `Theme.qml` holds every colour, size and duration.
- `ui/shaders` draw the painting's light and water, the block-built wordmark and rounded pictures. After changing one, run `ui/build-shaders.sh`.
- The classes next to it (`Modpack`, `Game`, `Accounts`, `Updater`, `PlayerLibrary`, `Prefs`, `Scenes`, `Shell`) are what the interface can see, as the QML module `Aetheria.Core`.
- `launcher/ui/MainWindow.cpp` is the window frame around it.
- `Stage.qml` is the picture above the Play button. It can also show 3D scenes made in Blender: [docs/SCENES.md](docs/SCENES.md).

## Build it

**On GitHub:** every push to `main` or a `claude/` branch runs `.github/workflows/windows.yml`. It builds the setup, installs it on a clean Windows machine, installs the modpack and presses Play. `.github/workflows/linux.yml` does the same for the AppImage, on Ubuntu 22.04 and 24.04. The finished files and the screenshots are attached to the run.

**On Windows:** Visual Studio with C++, a JDK 17, [vcpkg](https://github.com/microsoft/vcpkg), [Inno Setup 6](https://jrsoftware.org/isinfo.php), and Qt 6.9 or newer for MSVC with the Qt Network Authorization, Image Formats, Quick 3D, Quick Timeline and Shader Tools components. From a developer prompt:

```bash
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=C:/Qt/6.11.2/msvc2022_64 -DCMAKE_TOOLCHAIN_FILE=C:/vcpkg/scripts/buildsystems/vcpkg.cmake -DLauncher_ENABLE_JAVA_DOWNLOADER=ON -DCMAKE_INSTALL_PREFIX=install
```

```bash
cmake --build build --target install
```

```bash
iscc AetheriaLauncher.iss
```

The program keeps the names `prismlauncher.exe` and `%APPDATA%\PrismLauncher`, because Microsoft sign-in and existing installations depend on them. It also still uses Prism Launcher's Microsoft client ID and CurseForge key. Prism asks forks to [get their own](https://prismlauncher.org/wiki/development/) and set `Launcher_MSA_CLIENT_ID` and `Launcher_CURSEFORGE_API_KEY`.

The interface is set in [Hanken Grotesk](https://github.com/marcologous/hanken-grotesk), and the wordmark in Jacquard 24, both under the SIL Open Font License.

## License

The launcher code is licensed under **GNU General Public License v3.0 only (GPL-3.0-only)**. See [LICENSE](LICENSE) for the full license text.

Prism Launcher is also GPL-3.0-only. Original copyright and license notices from Prism Launcher and other upstream components must be preserved. Third-party libraries, icons, fonts, and other assets may have their own licenses; see their respective notices.

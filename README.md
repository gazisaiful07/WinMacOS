# WinMacOS
A macOS Tahoe-inspired Windows 10/11 desktop transformation. Windows remains the operating system.

**Status: development foundation, not a finished theme or release.** No Windows client UI compatibility tests have passed yet.

## Target experience
- Functional dock and top menu/status bar, launcher, search and control center.
- Real window caption controls on the left: red Close, yellow Minimize, green Maximize/Restore; true app full screen where supported.
- Finder-inspired native Explorer, icons, cursors, sounds, wallpaper, light/dark appearance and animations.
- One setup flow with reversible changes, no replacement of Windows system binaries and no security disabling.

## Architecture
Use Seelen UI for desktop components, Windhawk for compatible native window styling, and Windows-native theme settings. Use PowerToys for search where appropriate. Third-party packages remain separately licensed and are obtained from official distribution channels. No Apple assets are redistributed.

## Development
`scripts/Setup-Foundation.ps1` is the dependency setup foundation, not the complete installer. Run without switches to inspect compatibility and package IDs without installing. The `-Install` switch explicitly installs the listed dependencies. No mods are enabled by this script. See `docs/compatibility.md` and `profiles/caption-buttons.json` for the intended caption configuration. The profile is declarative, not a Windhawk import file.

## Release gate
Do not publish a full transformation until setup and rollback, actual native controls, Explorer, dock, menu bar, icons, light/dark modes and visual compatibility have been tested on Windows 10 22H2 and Windows 11 client builds. A Windows Server CI pass is not equivalent to testing a Windows desktop.

## Upstream
- https://github.com/eythaann/Seelen-UI
- https://windhawk.net/mods/caption-buttons-customizer
- https://github.com/ramensoftware/windhawk
- https://github.com/microsoft/PowerToys

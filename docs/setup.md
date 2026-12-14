# Developer setup (not a stable release)
Do not run on a production PC until tested in a disposable Windows client VM. Use a snapshot. The current build does not deliver one-click complete transformation.

1. Inspect platform with scripts/Get-Compatibility.ps1. Only the listed candidate x64 client builds are targeted.
2. Install official dependencies with Install.bat if approved. Existing packages are not removed by our scripts.
3. Save your original theme in Windows Personalization before any appearance changes. Run scripts/New-NativeTheme.ps1 to generate two native themes, fifteen original static 32px cursor roles, five desktop icons, a folder icon, four WAV sounds, and the existing 4K wallpapers. Nothing is applied by generation. Folder.ico can be applied to individual folders; global folder/application icon replacement is not implemented.
4. In a disposable Windows VM, run scripts/Apply-NativeTheme.ps1 -Mode Light (or Dark) -OriginalTheme 'C:\path\to\saved-original.theme'. It records the original saved theme path, backs up three appearance values and opens the native theme via Windows. Actual theme application and color mode must be confirmed in Personalization; high-DPI cursor and accessibility behavior is untested. Restore with scripts/Apply-NativeTheme.ps1 -Mode Restore. This reopens the saved theme and restores those three values; it is not an exact snapshot of every setting, multi-monitor slideshow or upstream app. The original theme and its resources must remain available.
5. Start Seelen UI, then run scripts/Load-SeelenTheme.ps1. Select WinMac Glass in Seelen settings. The CLI registration is session-only; use upstream settings for persistent install. Configure its top toolbar, apps menu, quick settings and dock via the app.
6. Windows 10: use Seelen dock, not the native Windows 11 dock mod. Caption controls are not implemented for Windows 10.
7. Windows 11 24H2/25H2: if evaluating native MacOS Style Dock, first disable Seelen dock and any conflicting taskbar mods. Use scripts/Open-NativeMods.ps1 -Component Dock, then follow upstream installation/settings. Do not force enable on other builds.
8. Windows 11: evaluate File Explorer Styler (Minimal Explorer11 or LiquidGlass preset) in the VM. Caption Buttons Customizer upstream was tested only on a specific 25H2 x64 build. On 25H2, review its DWM inclusion requirement and apply the candidate profile manually if explicitly approved. No DWM termination or automatic injection is performed here. Some Explorer/custom app captions are excluded.
9. Use PowerToys Run or Command Palette for Spotlight-like search. This is independent upstream software.
10. Rollback: disable the installed Windhawk mods using its own UI, sign out/in, restore Seelen preferences or unload our session theme using scripts/Load-SeelenTheme.ps1 -Unload, restore appearance, then revert any manually changed Windows wallpaper/icons. Leave preexisting software alone. The VM snapshot is the complete rollback path during development.

## Known gaps
Native caption support for Windows 10 and custom title bars, a complete system-wide icon pack, lock-screen customization, fully automated upstream setup and full rollback, signed installer and Windows-client visual testing remain open. The original theme CSS has not been verified against live widget DOM. Do not call this a complete release.

## References
- https://windhawk.net/mods/macos-style-dock
- https://windhawk.net/mods/caption-buttons-customizer
- https://windhawk.net/mods/windows-11-file-explorer-styler
- https://github.com/eythaann/Seelen-UI/blob/master/documentation/resource-guidelines.md
- https://github.com/eythaann/Seelen-UI/blob/master/documentation/theme-guidelines.md

Native theme format reference: https://learn.microsoft.com/en-us/windows/win32/controls/themesfileformat-overview. The new asset generator and theme-file checks run in Windows CI; desktop application and visual quality remain unverified.

## Control panel (development)
Open `Settings.bat` in the test VM to use the same scripts through the Settings window. If Windows PowerShell execution policy blocks a script, review and follow your administrator's policy; the launcher does not bypass or change it. Save a theme in Personalization and select the saved `.theme` file before applying either appearance. One worker runs at a time, and the panel reports its exit code. Native integration buttons open upstream guides, not installers. The existing Windows title bar is intentionally preserved in the panel until native traffic-light customization is validated. The Windhawk 2.0 beta CLI is not a required dependency. See https://windhawk.net/beta and https://github.com/eythaann/Seelen-UI/blob/master/documentation/resource-guidelines.md for upstream CLI status and session loading.

For optional preview, application and restoration of settings of already installed Windhawk mods, see [native integration](native-integration.md). This uses the optional 2.0 beta CLI, not automatic mod installation; it is not part of the default installer.

## Installed development package
On a disposable Windows client VM, download the CI development artifact after both Windows runner jobs pass, or extract the repository ZIP. Run `Setup.bat` to install the independent upstream packages through WinGet and copy WinMacOS to `%LOCALAPPDATA%\WinMacOS\App`. The installer adds per-user Start menu shortcuts for Settings, Companion and Uninstall, then opens Settings. It refuses to overwrite existing app or shortcut directories. No theme is automatically applied; save and choose the original theme in Settings, then apply Light/Dark. Upstream components and native mod activation still need the documented setup. The older Install.bat remains a dependency-only entry point.

To recover, close WinMacOS windows and first restore any native mod backups or disable the mods in the upstream UI, then undo Seelen preferences. Run Uninstall from the Start menu or the original extracted source. It opens the original saved theme when available, restores backed-up appearance values and removes matching WinMacOS shortcuts. The installed app is archived as RemovedApp-<id> under WinMacOS instead of recursively deleting user-added files. Keep original theme resources and backups. The independent packages are intentionally retained. If recovery fails, use the original VM snapshot; do not delete the backup. The CI package is a ZIP of tested tracked source, not a signed executable installer or a stable release.

## Windows 11 build 26300 (limited preview)
The x64 client build 26300 is accepted for WinMacOS app installation and native theme controls. Setup offers Seelen UI and PowerToys only; Windhawk native Dock, Explorer and caption presets remain gated out. For a dependency-free app installation, run `scripts/Install-WinMacOS.ps1` without `-InstallDependencies`. Seelen's dock and toolbar require manual setup and live verification. No 26300 desktop validation is claimed. Do not force native mods on this build.

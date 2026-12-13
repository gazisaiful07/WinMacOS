# Developer setup (not a stable release)
Do not run on a production PC until tested in a disposable Windows client VM. Use a snapshot. The current build does not deliver one-click complete transformation.

1. Inspect platform with scripts/Get-Compatibility.ps1. Only the listed candidate x64 client builds are targeted.
2. Install official dependencies with Install.bat if approved. Existing packages are not removed by our scripts.
3. Run scripts/New-Artwork.ps1 to generate original 4K wallpapers and a folder icon. Select wallpaper through Windows Personalization. Folder.ico can be applied to individual folders using Properties > Customize. No global icon replacement is implemented.
4. Run scripts/Apply-Appearance.ps1 -Mode Light or -Mode Dark. Restore-Appearance.bat restores only the three personalization registry values this script changes. It does not restore manually changed wallpaper, icons or upstream software.
5. Start Seelen UI, then run scripts/Load-SeelenTheme.ps1. Select WinMac Glass in Seelen settings. The CLI registration is session-only; use upstream settings for persistent install. Configure its top toolbar, apps menu, quick settings and dock via the app.
6. Windows 10: use Seelen dock, not the native Windows 11 dock mod. Caption controls are not implemented for Windows 10.
7. Windows 11 24H2/25H2: if evaluating native MacOS Style Dock, first disable Seelen dock and any conflicting taskbar mods. Use scripts/Open-NativeMods.ps1 -Component Dock, then follow upstream installation/settings. Do not force enable on other builds.
8. Windows 11: evaluate File Explorer Styler (Minimal Explorer11 or LiquidGlass preset) in the VM. Caption Buttons Customizer upstream was tested only on a specific 25H2 x64 build. On 25H2, review its DWM inclusion requirement and apply the candidate profile manually if explicitly approved. No DWM termination or automatic injection is performed here. Some Explorer/custom app captions are excluded.
9. Use PowerToys Run or Command Palette for Spotlight-like search. This is independent upstream software.
10. Rollback: disable the installed Windhawk mods using its own UI, sign out/in, restore Seelen preferences or unload our session theme using scripts/Load-SeelenTheme.ps1 -Unload, restore appearance, then revert any manually changed Windows wallpaper/icons. Leave preexisting software alone. The VM snapshot is the complete rollback path during development.

## Known gaps
Native caption support for Windows 10 and custom title bars, a complete icon pack, cursor/sound/lock-screen customization, fully automated upstream setup and full rollback, signed installer and Windows-client visual testing remain open. The original theme CSS has not been verified against live widget DOM. Do not call this a complete release.

## References
- https://windhawk.net/mods/macos-style-dock
- https://windhawk.net/mods/caption-buttons-customizer
- https://windhawk.net/mods/windows-11-file-explorer-styler
- https://github.com/eythaann/Seelen-UI/blob/master/documentation/resource-guidelines.md
- https://github.com/eythaann/Seelen-UI/blob/master/documentation/theme-guidelines.md

# Native integration (experimental)
The Windows 11 dock is the real taskbar via the official MacOS Style Dock mod, not a WinMacOS overlay. The menu bar remains Seelen's toolbar; on Windows 10 use Seelen's dock and toolbar. Never run two dock implementations simultaneously. The Explorer mod provides the upstream OS26 Liquid Glass theme. Caption uses native traffic lights on supported standard Win32 windows; green maximizes/restores, not universal macOS Spaces.

## Optional automation for already installed mods
The Windhawk 2.0 CLI is optional and beta. Install the corresponding mod from official Windhawk yourself, review upstream prerequisites and take a VM snapshot. The preset script does not install, enable, disable, inject, change global process inclusion, or restart DWM. It does not auto-elevate or change security settings. Existing mod settings are merged rather than reset. Apply requires a deliberate conflict confirmation; Caption additionally requires a risk confirmation. Preview performs a CLI dry-run. Before apply, the existing settings are saved under LOCALAPPDATA/WinMacOS/Windhawk/<mod id>/original.json. Restore writes that original settings map after a dry run. Keep the backup; to begin a fresh transaction after restoring and checking, manually archive the prior backup. Do not edit mod settings in the Windhawk UI concurrently.

Examples (in a disposable Windows 11 x64 VM with the official CLI):
```powershell
.\scripts\Set-NativeModPreset.ps1 -Component Dock
.\scripts\Set-NativeModPreset.ps1 -Component Dock -Mode Apply -ConfirmNoConflict
.\scripts\Set-NativeModPreset.ps1 -Component Explorer -Mode Apply -ConfirmNoConflict
.\scripts\Set-NativeModPreset.ps1 -Component Dock -Mode Restore
```
Apply and Restore require explicit administrator PowerShell. If needed supply -CliPath to the official executable. Caption is gated to build 26200 and requires -ConfirmCaptionRisk for Apply. Review the upstream DWM requirements manually; this tool never changes them. Unknown CLI formats/errors stop execution. The script is not yet tested with a live Windhawk installation; CI validates syntax and profiles only.

For the menu bar and Windows 10 dock: load WinMac Glass in the running Seelen UI, select it in settings, choose the top toolbar, enable the app launcher and quick settings modules, and use the bottom Seelen dock only on the Seelen path. The actual toolbar layout and all live visual changes still need client tests.

References: https://windhawk.net/mods/macos-style-dock ; https://windhawk.net/mods/windows-11-file-explorer-styler ; https://windhawk.net/mods/caption-buttons-customizer ; https://windhawk.net/beta ; https://github.com/ramensoftware/windhawk/tree/main/src/windhawk-core/cli/src/commands/mods

# WinMacOS
A macOS Tahoe-inspired Windows 10/11 desktop transformation. Windows remains the operating system.

**Status: development integration build, not a finished theme or release.** No Windows client UI compatibility tests have passed yet.

## Target experience
- Functional dock and top menu/status bar, launcher, search and control center.
- Real window caption controls on the left: red Close, yellow Minimize, green Maximize/Restore; true app full screen where supported.
- Finder-inspired native Explorer, icons, cursors, sounds, wallpaper, light/dark appearance and animations.
- One setup flow with reversible changes, no replacement of Windows system binaries and no security disabling.

## Architecture
Use Seelen UI for the toolbar and other desktop components, and its dock on Windows 10. On supported Windows 11 builds, evaluate Windhawk MacOS Style Dock on the real taskbar with the Seelen dock disabled. Use Windhawk for compatible native window styling and Windows-native theme settings. Use PowerToys for search where appropriate. Third-party packages remain separately licensed and are obtained from official distribution channels. No Apple assets are redistributed.

## Development
`scripts/Setup-Foundation.ps1` is the dependency setup foundation, not the complete installer. Run without switches to inspect compatibility and package IDs without installing. The `-Install` switch explicitly installs the listed dependencies. No mods are enabled by this script. See `docs/compatibility.md` and `profiles/caption-buttons.json` for the intended caption configuration. The profile is declarative, not a Windhawk import file.

## Release gate
Do not publish a full transformation until setup and rollback, actual native controls, Explorer, dock, menu bar, icons, light/dark modes and visual compatibility have been tested on Windows 10 22H2 and Windows 11 client builds. A Windows Server CI pass is not equivalent to testing a Windows desktop.

## Upstream
- https://github.com/eythaann/Seelen-UI
- https://windhawk.net/mods/caption-buttons-customizer
- https://github.com/ramensoftware/windhawk
- https://github.com/microsoft/PowerToys

## Open source and compatibility
Original WinMacOS integration code is [MIT licensed](LICENSE). See [third-party notices](THIRD-PARTY.md) and [contributing](CONTRIBUTING.md). No paid dependency is required by the current design. `scripts/Get-Compatibility.ps1` reports a candidate platform without changing settings. Platform choices in `profiles/platforms.json` are not yet implemented or tested; unsupported builds must remain unchanged.

## Implemented development components
- `Install.bat`: opt-in dependency installation only.
- `scripts/Apply-Appearance.ps1` and `Restore-Appearance.bat`: backup, apply, restore three per-user appearance registry values.
- `themes/seelen/winmac-glass/metadata.yml`: original Seelen CSS theme; live visual validation pending.
- `scripts/New-Artwork.ps1`: original light/dark 4K wallpapers and a blue folder icon generator.
- `scripts/Open-NativeMods.ps1`: build-gated upstream documentation links; does not install or activate mods.

See [developer setup and gaps](docs/setup.md). No full installer or system-wide rollback is claimed. Windows 10 native traffic-light buttons and universal custom title bars remain unimplemented. The upstream caption mod is validated by its author only on a specific Windows 11 25H2 x64 build. The native theme and foundation CI checks passed; client visual testing is still pending.

### Native appearance assets
`scripts/New-NativeTheme.ps1` compiles the original `src/NativeAssets.cs` generator and produces two Windows `.theme` files referencing 15 static cursor roles, 5 desktop icons, 4 sounds and 4K wallpapers. `scripts/Apply-NativeTheme.ps1` opens a native theme after saving a reference to a user-saved original theme and backing up the three appearance values. Restore reopens that original theme; no claim of complete state restoration. Global icon replacement and desktop UI validation remain pending. No Apple assets are used.

Previous foundation CI passed on Windows Server 2022 and 2025 (run 49150495686). Native asset compilation and file-format checks also passed on both runners ([run 49150856270](https://github.com/gazisaiful07/WinMacOS/actions/runs/49150856270)).

### WinMacOS Settings (development)
`Settings.bat` opens the WPF control panel. It detects the candidate platform and provides explicit controls for choosing a saved original theme, applying Light/Dark, restoring appearance, installing dependencies, loading/unloading the Seelen session theme, and opening build-gated native mod guides. Mutating actions are blocked on unsupported builds. A separate worker process runs each script; zero exit does not prove visual application. No execution policy changes, auto-elevation, or automatic Windhawk injection. The WPF load and script syntax validation are included in CI, but interaction tests and native mod automation are pending.

### Native mod integration (experimental)
The [native integration guide](docs/native-integration.md) explains `scripts/Set-NativeModPreset.ps1` and `profiles/native-mods.json`. For already installed upstream Windhawk mods, the script previews settings via the optional Windhawk 2 CLI, merges the chosen preset, backs up the existing settings, and can restore them. The Dock uses the native taskbar mod, Explorer selects OS26 Liquid Glass, and Caption uses left-side traffic lights (Windows 11 build 26200 only). Menu bar and Windows 10 dock remain Seelen-based; the Glass theme exposes text size and hover scale controls. Mod installation, activation, DWM prerequisites and live testing remain manual. No full system-wide transformation or Windows 10 native caption implementation is claimed.

The Settings WPF load/syntax CI run 49151274575 succeeded; the native preset checks also passed in run 49152076590 (syntax and profile checks only). See https://github.com/gazisaiful07/WinMacOS/actions/runs/49151274575.

### Desktop Companion
`Companion.bat` and the Settings shortcuts open the new WPF desktop tools: Spotlight-style local filename/app search, Launchpad-style app-name tiles, real default audio volume and mute controls, Windows settings shortcuts, and notification settings access. See [companion documentation](docs/companion.md). No desktop-wide search index, global hotkey, custom notification feed, or direct network/brightness toggles are claimed. New CI checks cover catalog filtering, invalid targets, Core Audio compilation and XAML load; actual application launching, audio and UI still require client validation.

### Installed development package
`Setup.bat` now installs WinMacOS under the current user's LocalAppData and adds Start menu shortcuts after explicitly approved upstream dependency installation. It opens Settings for saved-original-theme selection and appearance application. `Uninstall.bat` restores the recorded appearance where possible and deactivates the installed app by archiving it, preserving backups and independent upstream software. Existing upstream mods and Seelen preferences still require separate recovery; this is not full system rollback. The Windows CI workflow now checks the installer manifest and publishes a source ZIP and SHA256 file after both runner jobs pass. Installer manifest checks and package build passed in run 49203250944; previous Companion compilation and search tests passed in run 49173482635.

**Stable release blockers:** automatic native mod activation, permanent Seelen configuration, system-wide application icons, Windows 10 native traffic lights, lock screen, macOS window animations, scheduled appearance, complete recovery verification and real Windows desktop testing. Do not install on a production system until the client test matrix is satisfied.

### Desktop controls and grouped presets
Control Center now exposes direct brightness for a single supported WMI display, native Windows window-motion enable/reduce/restore controls, and a shortcut to actual Windows lock-screen personalization. Uninstall restores saved motion preference. This does not replace the secure lock screen or implement macOS Genie animations.
`scripts/Apply-DesktopPresets.ps1` groups Preview, Apply and Restore of already installed Windhawk Dock and Explorer presets. Caption is an explicit optional Windows 11 25H2-only operation. It attempts rollback of previously completed components if apply fails. The optional Windhawk 2 beta CLI, manual mod installation, activation and conflict review are still prerequisites. Seelen menu-bar configuration is still manual. The new controls and grouped presets have not yet passed live Windows desktop tests. See the Actions page for CI status.

### App window chrome and Spotlight shortcut
WinMacOS Settings and Companion use functional left-side close, minimize, maximize/restore buttons through WPF WindowChrome (high-contrast mode keeps native chrome). Native captions in other applications still depend on compatible Windhawk integration. Setup optionally assigns Ctrl+Alt+F12 to the Companion Start menu shortcut; Explorer must recognize the shortcut and no existing binding may conflict. Uninstall removes the corresponding matching shortcut. New WPF load tests include the custom chrome; real click, resize, snap, monitor and high-DPI tests remain required.

Previous desktop-extras CI and packaging passed in [run 49204079407](https://github.com/gazisaiful07/WinMacOS/actions/runs/49204079407). The new changes are unverified until their own CI completes. This remains a development build, not v1.0.

### Build 26300 compatibility hotfix
Windows 11 x64 build 26300 now has a limited preview profile. The app installer and native theme entry point accept it, and dependency setup offers Seelen UI and PowerToys without Windhawk. Native taskbar, Explorer and caption presets remain disabled. App-only installation is available via `scripts/Install-WinMacOS.ps1` without `-InstallDependencies`. The new CI checks validate build mapping and mod restrictions; actual 26300 desktop behavior remains untested. Previous custom chrome and package CI passed in run 49204489844.

### Seelen desktop layout preset
The Settings panel now exposes schema-checked layout preview/apply/restore for Seelen. Build 26300 uses the centered bottom Seelen dock and top toolbar; 26100/26200 use a toolbar-only preset by default. Existing configuration is backed up before writing, and restore refuses to overwrite subsequent changes. Seelen must be closed for writes and restarted manually. Glass theme selection remains manual. See the setup guide for the prerequisites. Live desktop validation and the complete transformation remain pending. The preceding 26300 hotfix CI and packaging passed in run 49205006455. New layout tests are included in CI.

### Combined desktop apply and recovery
Settings now has Apply desktop - Light, Apply desktop - Dark, and Restore desktop. Save the original theme, complete Seelen first-run setup, and exit Seelen before applying. The workflow previews the Seelen schema, backs up its settings, applies the layout and Windows theme, and attempts rollback if an operation fails. Restart Seelen and load/select WinMac Glass manually. Uninstall uses the same supported recovery workflow. Successfully restored Seelen transactions are archived so a later apply is possible. Build 26300 still excludes native Explorer/caption mods and this is not a completed system transformation. Previous layout CI and packaging passed in run 49206128584; the combined workflow has new syntax and WPF load checks, not desktop integration tests.

### Finder and automatic appearance
WinMac Finder is a separate file browser with working favorites, drive navigation, literal name filtering, file launch and folder creation. It retains the existing Explorer association and does not restyle the native Explorer. It is included in the app installer and Start menu. The Settings panel also exposes an optional current-user task for Windows light/dark preferences at 07:00, 19:00 and sign-in after a backed-up appearance has been applied. This does not automatically switch wallpaper, sound schemes or third-party themes. Restore desktop and uninstall disable the owned task. The new Finder catalog and WPF load checks and schedule syntax checks are included in CI. Actual app interaction and scheduled task execution have not been verified on Windows client. Previous combined desktop apply CI passed in run 49207778186. Stable release gates remain unchanged.

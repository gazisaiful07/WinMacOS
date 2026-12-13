# Compatibility and rollback
This is a development checklist, not a tested installation guide.

## Caption controls
The upstream Caption Buttons Customizer supports moving and styling standard native captions. The candidate profile is stored in profiles/caption-buttons.json. Do not write Windhawk internal settings directly: its configuration is version-dependent.
The mod requires explicit inclusion of the critical DWM process in Windhawk. Enable only after a restore path and test environment are ready. Do not force-kill DWM as part of setup. Disable the mod and sign out/in to restore shared button glyphs. See https://windhawk.net/mods/caption-buttons-customizer.
Keep known exclusions until validated. Explorer tabs require separate styling to avoid overlap. Chrome, Office, Adobe, Electron and other custom-drawn title bars may require per-app work and may not support full replacement. The green button maps to native maximize/restore, not universal macOS full-screen Spaces.

## Required manual tests (all pending)
- Windows 10 22H2 x64; Windows 11 x64 23H2/24H2/25H2 where applicable.
- 100%, 125%, 150% scaling; multi-monitor; light/dark; high contrast.
- Native caption buttons: click/hover, disabled states, minimize/restore, maximize/restore, close confirmation, drag, snap.
- Explorer tabs and navigation; browsers; Office; Adobe; elevated apps; custom title bars.
- Dock running state, pinning, app switching, tray, start/search, full-screen games, multiple monitors.
- Reboot/sign-in, upgrade, uninstall; restore original settings; preserve existing files and apps.
- Keyboard and accessibility tests.

## Safety
Do not disable Defender, Secure Boot, or signature checking. Do not replace system DLLs. Do not claim client compatibility from a Windows Server CI syntax check. Preserve any preexisting dependencies during rollback.

# Desktop Companion (development)
Open Companion.bat or the Desktop Companion buttons in Settings.bat. The PowerShell entry point also accepts -Mode Spotlight, Launchpad, ControlCenter or Notifications.

- Spotlight filters Start menu applications, Windows Settings destinations and the names of the first 150 visible top-level entries in each available Desktop, Documents, Pictures and Downloads folder. It does not index file contents, recurse through subfolders or search the entire drive. Catalog stays in memory and is not uploaded.
- Launchpad displays a searchable app-name tile grid, launches Start menu application IDs via Explorer and supports Enter/double-click. Custom app icons and shell hotkeys are not implemented.
- Control Center reads and sets the current default multimedia audio output using Windows Core Audio and supports mute/unmute. Volume changes require the explicit Set volume button. Other controls open real Windows Settings pages; they are not direct Wi-Fi, Bluetooth, brightness or focus toggles.
- Notifications opens the native notification settings and explains the Windows 10/11 keyboard shortcut; no notification feed, interception or native notification center replacement is implemented.

## Client validation still required
Use a disposable Windows 10/11 VM. Check traditional and Store app launches, files with Unicode/spaces, keyboard navigation, default audio endpoint changes, no audio endpoint, mute and volume at 0/100, Settings destinations, high DPI and accessibility. CI tests pure search behavior, rejects malformed launch targets, compiles Core Audio interop and loads WPF without interacting with audio or applications.

References:
- https://learn.microsoft.com/en-us/windows/configuration/store/find-aumid
- https://learn.microsoft.com/en-us/windows/win32/coreaudio/endpoint-volume-controls
- https://learn.microsoft.com/en-us/windows/apps/develop/launch/launch-settings

# Architecture

MacroPad is a local, Windows-first system-tray utility built on the WPF runtime included with Windows PowerShell. This keeps the first release dependency-free, fast to start, and able to use native Windows APIs directly. The source layout deliberately separates responsibilities so it can later move to a compiled .NET WPF shell without changing the domain or configuration contracts.

## Layers

- `src/UI` owns WPF windows, visual layout, and user interaction only.
- `src/Models` defines structured configuration objects (`Button`, `Profile`, and `AppConfiguration`).
- `src/Configuration` creates and validates configuration data and converts it to/from JSON.
- `src/Persistence` reads and atomically writes the local JSON settings file.
- `src/Actions` validates structured action data and starts supported local actions asynchronously.
- `src/Profiles` owns profile lifecycle operations (create, rename, duplicate, delete, icon assignment) plus active-profile recovery and switching.
- `src/Macros` owns serialized sequential workflows, step validation/editing, asynchronous delay scheduling, and cancellation state.
- `src/Variables` provides a local variable source, reference resolution, shell-literal encoding, and usage discovery; it is intentionally isolated so other sources can be added later.
- `src/System` supplies native OS integrations and monitoring boundaries, currently the notification-area icon plus a lightweight system-monitor service placeholder.
- `src/System/LogService.ps1` provides best-effort, local-only diagnostics with sanitized event messages; it does not transmit telemetry.

## Configuration contract

Configuration is a versioned JSON document containing profiles and an active profile ID. Buttons retain an action type plus an action configuration object (`target` today), so adding action executors does not alter the UI or stored layout. IDs are UUIDs and imported images are copied into the app's local `data/images` directory using a UUID filename; configuration stores only a portable relative reference. This makes future JSON export/import and a marketplace transport straightforward.

## Execution path

`App.ps1` loads models and services, loads the configuration, initializes the shell, and hands the active profile to the UI. A button click is routed through `ActionDispatcher`; no button behavior is embedded in XAML or UI event handlers.

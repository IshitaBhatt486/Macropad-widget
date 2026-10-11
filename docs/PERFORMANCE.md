# Performance review

MacroPad is designed for quick local interaction, so this review focuses on the visible path: configuration load, window creation, a key press, and the small status monitor.

## Decisions made

- **Startup:** configuration is read once at launch. The persistence layer now writes only when creating or migrating configuration, rather than rewriting JSON on every startup.
- **UI responsiveness:** action execution uses `Start-Process` without `-Wait`. The UI thread only validates a small amount of local data before launching an action.
- **System monitor:** CPU/RAM collection runs in a native `System.Threading.Timer` callback every **2 seconds**. The WPF thread reads only a cached snapshot every 350 ms and changes the displayed text only when a new sample sequence arrives. This gives a prompt-looking display without expensive high-frequency system calls or needless redraws.
- **Cleanup:** the monitor timer and its UI refresh timer are disposed when the main window closes, including the normal explicit application exit path.
- **Filesystem work:** image files are copied only when chosen by a user; button rendering resolves image paths only during grid rendering, not on monitor updates.
- **Memory:** images use WPF `BitmapImage` with `OnLoad`, releasing their source file handles promptly. Profile duplication deep-copies the configuration data to prevent shared mutable layouts.

## Deliberately not optimized yet

- The nine-key grid is inexpensive to reconstruct after an edit or profile change; virtualizing it would add complexity with no perceived benefit.
- Action launch failures that occur *after* process creation cannot be synchronously observed without making the launch path slower or more complex. Validation covers the pre-launch failures that matter to users.
- The monitor has no historical chart or per-process detail, avoiding both data retention and a dashboard-style UI.

## Validation performed

- Configuration/profile/action tests run from `tests/Run-Tests.ps1`.
- GUI smoke testing confirms the application survives startup with the native monitor initialized.
- The monitor uses only `GetSystemTimes` and `GlobalMemoryStatusEx` from `kernel32.dll`; no cloud API, background subprocess, or external library is involved.

## Release-candidate benchmark

`scripts/Benchmark.ps1` was run locally on 2026-09-11. Results are machine-dependent, but this run measured configuration load at **19.93 ms**, two profile-switch assignments at **39.23 ms**, basic asynchronous shell-action dispatch at **108.70 ms**, and macro scheduling at **98.62 ms**. The action and macro numbers measure dispatch/scheduling only; MacroPad intentionally does not wait for an externally launched process to complete.

The WPF application startup smoke test remained alive after launch. No latency optimization was applied beyond removing unnecessary configuration writes, caching monitor results, and keeping process execution asynchronous.

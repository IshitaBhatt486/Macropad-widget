# MacroPad

A lightweight, local Windows macropad with a customizable 3-by-3 key grid. No installer, account, or package dependencies are needed.

## Run

Requires Windows 10/11 and Windows PowerShell 5.1 (included with Windows).

Download/extract the project, open PowerShell in the project folder, then run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\src\App.ps1
```

The first launch creates `data\config.json` and adds Robotics, Development, and Media profiles. Each default key opens Firefox.

Closing the window hides MacroPad to the notification area. Use the tray icon to show it again or choose **Exit** to quit.

## Customize

Right-click any key to change its label, image, or action. Keys can open applications, websites, files, folders, PowerShell commands, or macros.

Use **P** to manage profiles, **Macros** to build multi-step workflows, and **Vars** to define reusable values.

## Optional commands

Run tests:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
```

Create a portable source ZIP:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Package.ps1
```

See [Troubleshooting](TROUBLESHOOTING.md) for help.

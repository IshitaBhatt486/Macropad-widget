<p align="center">
  <picture>
    <source srcset="assets/banner.webp" type="image/webp">
    <img src="assets/banner.gif" alt="A hand-drawn stick figure taps keys on a giant 3-by-3 MacroPad, sending app icons flying out of the top" width="960">
  </picture>
</p>

# MacroPad
<!-- stats:start --><!-- stats:end -->

A lightweight, local Windows macropad with a customizable 3-by-3 key grid. No installer, account, or package dependencies are needed.

<p align="center"><img src="assets/screenshot.png" width="420" alt="Nine customised keys"></p>

## Features

- **Nine keys, three profiles**, switched with one click.
- **Seven actions:** open apps, sites, files or folders, run PowerShell, or start a macro.
- **Macros and variables** for multi-step routines.
- **Global shortcut** to show or hide it, and live CPU and memory at the top.
- **Nothing to install:** it is plain PowerShell, works offline and has no account.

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

See [Troubleshooting](docs/TROUBLESHOOTING.md) for help.

## In numbers

27 shortcuts (3 profiles × 9 keys) · 7 action types · 0 dependencies to install · 0 network services.
Measure it on your machine with `scripts\Benchmark.ps1` (configuration load, profile switch, action dispatch, macro scheduling).

The formulas are explained in [the maths](docs/math.md).

## Licence

Open source under the [MIT Licence](LICENSE).

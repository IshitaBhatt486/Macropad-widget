# Troubleshooting

## MacroPad will not start

Run from Windows PowerShell with the command in the README. If configuration JSON is malformed, MacroPad preserves a `.corrupt` copy next to `data/config.json`; fix or replace `config.json` and restart.

## A key reports a missing target

Open its editor and check the target path after variable substitution. Paths must exist on this computer. Undefined `${VARIABLE}` references intentionally fail rather than becoming empty text.

## Global shortcut does not work

Choose another shortcut in Settings. Windows cannot register a shortcut already claimed by another process. Changes apply after restarting MacroPad.

## Custom image is missing

Images are copied to `data/images`. Restore that directory from backup, or select the image again in the button/profile editor.

## Need diagnostics

Review `data/logs/macropad.log`. It is local only and avoids command targets and variable values.

<div align="center">

# System-Hide

**Hide files and folders the Windows way — System + Hidden attributes, with a friendly menu and drag & drop.**

An interactive batch utility that flips the `+s +h` / `-s -h` attributes on files and folders you pick: everything in a folder, a numbered multi-select list, typed paths, or items dragged onto the script icon. Nothing is ever deleted, encrypted or moved — only attributes change, and Unhide is always one menu away.

[![offline 100%](https://img.shields.io/badge/offline-100%25-0b7d72)](#privacy)
[![zero dependencies](https://img.shields.io/badge/dependencies-0-2ea44f)](#requirements)
[![no telemetry](https://img.shields.io/badge/telemetry-none-0b7d72)](#privacy)
[![Persian and English](https://img.shields.io/badge/i18n-fa%20%C2%B7%20en-d4a72c)](#requirements)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache--2.0-blue)](#license)

**Direct download (V6):** [System-Hide.bat](https://github.com/Polaris-Void/System-Hide/releases/download/V6/System-Hide.bat)

English | [فارسی](README.FA.md)

</div>

---



<p align="center"><img src="PREVIEW.png" alt="System-Hide" width="100%"></p>

## Why System + Hidden?

Explorer has two layers of invisibility. *Hidden* items appear the moment
someone ticks “Hidden items”. *System + Hidden* items stay invisible until
“Hide protected operating system files” is also unchecked — the same
treatment Windows gives its own plumbing. System-Hide applies (and
removes) exactly that pair of attributes, recursively for folders.

## Features

- **Hide / Unhide modes** with three ways to pick targets:
  1. **Everything in this folder** — with a preview list and confirmation
  2. **Select from list** — numbered items with `[H]` (Hidden and/or System) / `[V]` and `[D]`/`[F]`/`[L]` (link)
     markers; toggle by `1 3 5`, `1,3,5` or ranges like `1-3`, `A` all,
     `C` clear, `Y` process
  3. **Drag & drop / type path** — drop items into the window, or type a
     path; spaces, `&` and `!` in names survive intact
- **Drop onto the icon** — drag files/folders onto `System-Hide.bat` itself
  and choose Hide or Unhide from the menu that opens
- **Links you pick are never followed** — a junction/symlink you select or type is shown as `[L]` and skipped (counted as skipped), so hiding a link cannot change its target tree. A junction/symlink *inside* a chosen folder is part of its contents (`attrib /s /d`); whether Windows follows it there is up to `attrib`, so do not hide a folder that contains a junction pointing outside it
- **Drive roots are refused** — a drive root or UNC share root (however typed: `C:\`, `C:\.`, `C:\folder\..`, `\\?\C:\`, `\\.\C:\`) is skipped, and “Everything in this folder” refuses to run at a drive root
- **Recursive for folders** — contents get the same attributes (`/s /d`).
  This applies to Unhide too: unhiding a folder removes `+s +h` from
  **everything inside it**, including items that were already hidden
  before System-Hide ever touched them
- **Self-protecting** — the script itself is skipped by full path when dropped/typed (a same-named file elsewhere is treated normally), hiding the script's own folder or any folder above it is refused (it would hide the script), and if a bulk operation still catches the script file its exact previous Hidden/System state is restored
- **Confirmations everywhere** — preview + Y/N before anything changes,
  with an honest final count: succeeded, failed and skipped items
  (`attrib` results are checked per item; failures show as `[FAIL]`,
  an unreadable folder counts as failed, never as success)
- No admin rights, no install, no network — pure `attrib`

<a name="requirements"></a>
## Requirements

Windows 10/11. No administrator rights needed for your own files
(items owned by other accounts or the system may refuse attribute
changes; those are reported as `[FAIL]` and counted separately in the
final count, never as success).

## Usage

1. Put `System-Hide.bat` in (or near) the folder you want to work on and
   double-click it — or drag items straight onto its icon.
2. Choose **[1] Hide** or **[2] Unhide**, then how to pick targets.
3. Review the preview, confirm with `Y`, done.

To see what you hid: Explorer → View → show **Hidden items** and uncheck
**Hide protected operating system files** in Folder Options — or simply
run System-Hide and Unhide them.

> ⚠️ **Hidden is not encrypted and not access control.** Anyone who knows
> the trick (or runs `attrib` / `dir /a`) can see and open these files.
> Use it to declutter and keep casual eyes away — not to protect secrets.
> Also remember what you hid and where; the script keeps no list.

## Exactly what changes

<table width="100%">
<thead><tr><th align="left">Item</th><th align="left">Effect</th></tr></thead>
<tbody>
<tr><td align="left">Chosen files</td><td align="left"><code>attrib +s +h</code> (Hide) or <code>attrib -s -h</code> (Unhide)</td></tr>
<tr><td align="left">Chosen folders</td><td align="left">Same attributes on the folder <strong>and everything inside it</strong> (<code>/s /d</code>) — in Unhide mode this also unhides items that were hidden before, not only ones System-Hide hid</td></tr>
<tr><td align="left">File contents / names / locations</td><td align="left">Never touched — nothing is deleted, encrypted or moved</td></tr>
<tr><td align="left">The script itself</td><td align="left">Skipped by full path; its folder and folders above it are refused in Hide mode; if a bulk operation catches it, its exact previous Hidden/System state is restored</td></tr>
<tr><td align="left">Registry / system settings</td><td align="left">Nothing is touched</td></tr>
</tbody></table>

## Undo

Run the script, choose **Unhide**, pick the same items. Attributes return
to normal instantly — that is the whole design. Note the scope: unhiding
a folder unhides its entire contents recursively, so pick the folder
itself only if everything inside it should become visible.

## FAQ

**Will Windows or antivirus complain?** `attrib` is a built-in Windows
command; the script is plain text you can read before running.

**Can I hide a whole drive's contents?** Not by accident: “Everything in
this folder” refuses to run at a drive root, and a typed/dropped drive
root is skipped. You can still select individual folders at a root from
the list — think twice before hiding system folders, which can confuse
installers and updaters. Hide your folders, not Windows'.

**Does it work on USB drives?** Yes — attributes travel with the files.

<a name="privacy"></a>
## Privacy

Fully offline, zero telemetry. It runs `attrib` on items you selected
and nothing else. Dropped/typed paths pass through a temporary file in
`%TEMP%` that is deleted on normal exit; if you close the window or
press Ctrl+C mid-run that temp file (with the paths in it) can remain
in `%TEMP%` — delete `~sh_*.tmp` there if that matters to you. The exit
code is non-zero if the last operation had failures (including a
failed item-list build or temporary-file write). On normal exit the console colour and code page are restored (the window size stays 78x32). Names containing a `%VAR%` pair are handled in the numbered list; in typed/dropped paths such a name may still be expanded by `cmd.exe`, so check the preview before confirming.

## License

Released under the [Apache License 2.0](LICENSE). See [SECURITY.md](SECURITY.md)
for the security policy and legal disclaimer; report issues through the
repository's Issues tab.

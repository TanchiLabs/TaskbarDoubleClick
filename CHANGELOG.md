# TaskbarDoubleClick 1.0.0

Double-click a recognized closed pin to launch it. Running application buttons retain native single-click behavior. The utility runs offline and starts at login by default. Setup installs per user and preserves disabled startup on upgrades. Remove it through Windows Installed apps.

Interactive verification covered Settings launch, minimize and restore, pin rearrangement, Search and the tray flyout on one English Windows 11 25H2 x64 desktop (build 26200). Other languages, Windows 10 22H2, Windows 11 24H2, multiple monitors, mixed DPI and login remain unverified. After Explorer restarted, the resident stayed active and Settings passed the single-click, double-click, minimize and restore checks. Unknown taskbar layouts pass input through.

The resident used 0 ms CPU over 10 idle seconds, 0.60 MiB private working set and 5.50 MiB total working set. The helper reached 14.86–14.98 MiB in sampled interactions and exits after three idle seconds.

Setup is unsigned and Windows may display a reputation warning. Compare the full SHA-256 from Get-FileHash with SHA256SUMS.txt before installation. The second checksum identifies the installed application. TaskbarDoubleClick is distributed under the MIT License, copyright (c) 2026 TanchiLabs. The installer engine carries the separate Inno Setup license.

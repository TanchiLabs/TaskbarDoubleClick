![TaskbarDoubleClick mouse mark](assets/mark.png)

# TaskbarDoubleClick
**Every click, intentional.** Developed by [TanchiLabs](https://github.com/TanchiLabs).

Double-click a closed pinned application on the Windows taskbar to open it. The utility runs in the background and affects only supported application buttons.

**[Download the v1.0.0 x64 installer](https://github.com/TanchiLabs/TaskbarDoubleClick/releases/download/v1.0.0/TaskbarDoubleClick-v1.0.0-x64-Setup.exe)** · [SHA-256 checksums](https://github.com/TanchiLabs/TaskbarDoubleClick/releases/download/v1.0.0/SHA256SUMS.txt)

Verified on English Windows 11 25H2 x64 (build 26200). Windows 10, other Windows 11 versions and non-English configurations remain unverified. The installer is unsigned, so Windows may display a reputation warning.

| Where you click | Result |
| --- | --- |
| Closed, recognized pinned application | One click is ignored. Double-click to open. |
| Running application | Windows minimizes, restores or switches as usual. |
| Pinned application being dragged | Drag to rearrange it. |
| Start, Search, tray, clock or an unrecognized button | Windows handles the click. |
| Desktop, File Explorer or an application window | Normal mouse behavior. |

![Welcome page of the actual installer](docs/welcome.png)
![Taskbar click behavior in the installer](docs/behavior.png)

## Install and manage
Download the installer and checksum file above. Run the following in the download folder and compare the full hash with the setup line in SHA256SUMS.txt.

```powershell
Get-FileHash .\TaskbarDoubleClick-v1.0.0-x64-Setup.exe -Algorithm SHA256
```

Open Setup and select a dedicated writable folder. The default is `%LOCALAPPDATA%\TanchiLabs\TaskbarDoubleClick`. Setup installs for the current user, creates Start menu shortcuts and offers an optional desktop shortcut. Leave **Start TaskbarDoubleClick now** checked to use it immediately.

Use **Settings → Apps → Startup** or **Task Manager → Startup apps** to disable automatic startup. This affects future logins. Use the Start menu shortcut to start it manually. To remove it, open **Settings → Apps → Installed apps** (Apps & features on Windows 10) or use the Start menu uninstall shortcut. Task Manager shows TaskbarDoubleClick while it is running.

## Compatibility and troubleshooting
Tested on Windows 11 25H2 x64, build 26200, on one English taskbar. Tested closed and running Settings buttons and rearranging pinned applications. Windows 10 22H2, Windows 11 24H2, later builds and other display languages are targets awaiting desktop validation.

If one click still opens an application, check Task Manager for the resident process. The utility falls back to native behavior for unrecognized taskbar layouts, slow accessibility responses, swapped buttons and modified clicks. Explorer must expose the expected button class, application ID and English closed-pin label. A matching application ID alone cannot distinguish a running window. Windows 10 or a localized installation may pass all clicks through.

The installer recognizes the original legacy binary by hash and retains its files. After removing the package, you can launch the original executable in `%LOCALAPPDATA%\TaskbarDoubleClick`.

## Resources and privacy
On the tested desktop, a 10-second idle sample of the installed build used 0 ms of CPU, 0.60 MiB of private working set and 5.50 MiB of total working set. The temporary accessibility helper separately reached 14.86 MiB of resident memory in a sampled interaction. Its request wait times out after three idle seconds. Measurements vary with Windows and session state.

The resident waits for mouse events and has no tray icon, background network client, telemetry or updater. A session-wide mouse hook is necessary to intercept the first click. The helper examines Explorer accessibility information only for a candidate taskbar press. The utility keeps transient click state in memory. See [security and disclosure](SECURITY.md).

## Build
Install Visual Studio 2022 with Desktop development with C++ and a Windows SDK. Run `build.cmd` from the source checkout. Compile `installer\setup.iss` with Inno Setup 6.7.3. Find the executable in `build\` and the installer in `dist\v1.0.0\`. The installer engine is distributed under the [Inno Setup license](https://jrsoftware.org/files/is/license.txt).

The automatic push and pull request build uses a hosted Windows runner. Desktop tests in `tests\` move the pointer and interact with Settings and pinned buttons. Run them on an English test desktop with Settings closed and pinned, and with Apple TV pinned next to it for the drag test.

Report ordinary bugs through [GitHub Issues](https://github.com/TanchiLabs/TaskbarDoubleClick/issues). Include Windows build, display language and the button involved. Review screenshots and logs for private information before sharing. TaskbarDoubleClick is licensed under the [MIT License](LICENSE).

On the tested 25H2 desktop, the resident recovered after Explorer restarted. Closed and running buttons both exposed ScrollItem and an empty UI Automation ItemStatus. The helper retains the English closed-pin check until a language-independent running-state signal is verified.

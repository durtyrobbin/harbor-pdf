# Harbor PDF Windows installer

Build the independent x64 setup with Inno Setup 7.1.1 (or a compatible newer compiler):

```powershell
./packaging/harbor/build-installer.ps1 -PayloadDirectory E:/path/to/Harbor-PDF -OutputDirectory E:/path/to/installers -IsccPath E:/tools/InnoSetup/ISCC.exe
```

The payload is the prepared Harbor distribution, including its license notices. The version comes from `[workspace.package]` in Cargo.toml. Build output and a unique staged payload stay under OutputDirectory. The builder rejects reparse points and excludes runtime settings/recovery folders. No application binaries or setup executables are committed to Git.

Setup installs for the current user into `%LOCALAPPDATA%/Programs/Harbor/Harbor-PDF`. It registers Windows Installed apps/uninstall metadata, App Paths, Start Menu and optional desktop shortcuts with the Harbor icon and AppUserModelID. It does not change file associations, start background services, close applications automatically, or use upstream update channels. Close the app before upgrading if its executable is in use.

Uninstall removes only installer-owned files and registration. User-generated `HarborPDFData` settings, recovery files and documents are retained. The prepared PDF/Paint payload includes portable.txt; Studio already stores settings beside its executable. Keep the stable AppId for future upgrades.

The **PrintCraft PDF** task launches the bundled machine-wide printer setup with administrator approval. The task defaults to selected. It reuses PDF24's classic PostScript driver, downloads and verifies the pinned vendor MSI when needed, and binds the PrintCraft queue to PDF24's pipe. Printer setup failure is reported to the calling wizard. For unattended viewer-only installs, pass `/MERGETASKS="!printcraft"`. An administrator can also run the installed `setup-printcraft-printer.ps1` separately. The queue and PDF24 installation have a separate lifecycle from the per-user viewer. See the [drawing-set printing instructions](../../README.md#printing-a-revit-drawing-set-to-one-pdf-on-windows).

Setup executables are unsigned development builds. This packaging does not change the feature limitations in HARBOR-QUALIFICATION.md. An installer alone does not guarantee a healthy Windows Search index; verify Start discovery after installation.

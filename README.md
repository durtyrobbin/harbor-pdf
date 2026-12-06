# Harbor PDF

Independent native Windows PDF editor maintained for @durtyrobbin, derived from PdfCraft.

This fork preserves detachable document tabs, tab reordering, transfers between windows, and drops into Organize Pages. Printing retains architectural paper presets and scale controls with the native Windows printing backend.

Harbor has separate settings, recovery and IPC identities. Startup update checks are disabled; the manual updater points only to durtyrobbin/harbor-pdf. It never migrates the installed PdfCraft settings.

## Printing a Revit drawing set to one PDF on Windows

Harbor's Windows printer setup creates or upgrades the **PrintCraft PDF** queue using the PDF24 classic PostScript driver and its conversion service. The queue keeps its name in Revit. Harbor's viewer can also open PDFs without a virtual printer installed.

Run the Harbor PDF Windows installer, leave **Set up the PrintCraft PDF printer for Revit** checked, and approve the Windows administrator prompt. On first setup the printer component downloads the SHA-256-verified PDF24 Creator 11.36.1 x64 MSI (about 494 MiB) and installs its classic PostScript driver and Ghostscript converter. It reuses an existing classic PDF24 printer. Clear the printer task to install just the viewer.

For manual setup, run the helper beside Harbor PDF in an administrator PowerShell session. From a source checkout, run `packaging/harbor/setup-printcraft-printer.ps1` instead. The manual helper uses WinGet when the PDF24 queue is absent.

```powershell
& "$env:LOCALAPPDATA/Programs/Harbor/Harbor-PDF/setup-printcraft-printer.ps1"
Get-Printer -Name 'PrintCraft PDF' | Select-Object Name, DriverName, PortName
```

The driver should be `PDF24` and the port should be a `PDFPrint` pipe. For PDF24 installation and conversion settings, see the [PDF24 printer manual](https://creator.pdf24.org/manual/11/).

1. In Revit, open **Print** and choose **PrintCraft PDF**. Choose **Selected views/sheets**, open **Select**, and confirm the checked sheet count and print order. Then choose **Combine multiple selected views/sheets into a single file**.
2. For a 36 × 24 inch drawing set, open **Setup** and choose **ARCH D**, **Landscape**, **Center**, **Zoom 100%**, and **Vector Processing**.
3. Print the set. In PDF24 Assistant, choose **Save as**, **PDF**, **Best quality**, and **All pages**, then save the binder.

Before migration, the Microsoft driver repeatedly stopped partway through a 39-sheet Revit 2026 job. After switching the same PrintCraft PDF queue to PostScript, PDF24 received the entire job and converted it using Ghostscript. All 39 title blocks in the finished binder matched Revit's selected print order, and every page rendered at 36 × 24 inches.

When a printer stops mid-job, Harbor can sometimes preview surviving pages read-only. Print the source drawings again to obtain the missing sheets.

## Build

Use the repository's Rust toolchain and documented dependencies in docs/development.md. Supply the pinned craft-i18n build input and optional craft-fonts input as documented there, then run `cargo build --release -p pdfcraft`. Internal crate/binary names remain compatible; the Windows portable distribution uses Harbor-PDF.exe and portable.txt.

Only the Windows portable fork is being qualified. Legacy upstream installer recipes are not Harbor installers and must not be used to install this fork.

## Provenance

Fork base: db9955a2c7fa971d91ae966a7d26693434580bf7, including the original tab-window contribution. Full history and original copyright/credit remain intact. Original project: https://github.com/storytold/pdfcraft. This is not an official ArtCraft product.

Code remains MIT OR Apache-2.0; see LICENSE-MIT, LICENSE-APACHE, NOTICE and ATTRIBUTION.toml. Harbor's geometric H icon is original and carries the same license. Upstream trademark artwork is excluded from the current tree.

Windows portable development build: release compilation and 91 focused tests passed. See [HARBOR-QUALIFICATION.md](HARBOR-QUALIFICATION.md) for validation and remaining limits. No production release is claimed.

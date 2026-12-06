#Requires -Version 5.1
#Requires -RunAsAdministrator
[CmdletBinding()]
param([switch]$UseInstalledBackendOnly)

$ErrorActionPreference = 'Stop'
$name = 'Harbor PDF'
$legacyName = 'PrintCraft PDF'
$comment = 'Harbor PDF drawing-set printer using PDF24 PostScript.'

# Use the port configured by PDF24 so its service receives the spooled PostScript.
# FILE: and PORTPROMPT: would write raw printer data to the requested PDF path.
function Find-Queue([string]$queueName) {
    Get-Printer | Where-Object { $_.Name -eq $queueName }
}

$printer = Find-Queue $name
if (-not $printer) {
    $printer = Find-Queue $legacyName
}
if ($printer -and $printer.DriverName -notin @('Microsoft Print To PDF', 'PDF24')) {
    throw "$($printer.Name) uses another driver ($($printer.DriverName)). Check the queue before changing it."
}
$backend = Find-Queue 'PDF24'
if (-not $backend) {
    if ($UseInstalledBackendOnly) {
        # The printer installer downloads and verifies the pinned MSI, then retries.
        exit 20
    }
    $winget = Get-Command winget.exe -ErrorAction Stop
    $options = 'PRINTERTYPE=ps ADDLOCAL=PDF24Creator,PDFPrinter,PDFPrinterLegacy,Ghostscript,QPDF REGISTERREADER=No ADDOPENWITHPROGIDS=No DESKTOPICONS=No EXTENDSHELLCONTEXTMENU=No FAXPRINTER=No'
    & $winget.Source install --id geeksoftwareGmbH.PDF24Creator --exact --source winget --version 11.36.1 --architecture x64 --silent --custom $options
    if ($LASTEXITCODE -ne 0) {
        throw "PDF24 installation returned $LASTEXITCODE. Install its classic PostScript printer, then run this command again."
    }
    $backend = Find-Queue 'PDF24'
}
if (-not $backend -or $backend.DriverName -ne 'PDF24' -or $backend.PortName -notmatch '^\\\\[?.]\\pipe\\PDFPrint(?:-\d+)?$') {
    throw 'Set up the classic PDF24 PostScript printer and its PDFPrint pipe in PDF24 Settings, then retry.'
}
$driver = Get-PrinterDriver -Name $backend.DriverName
if ($driver.MajorVersion -ne 3 -or [IO.Path]::GetExtension($driver.DataFile) -ine '.ppd') {
    throw 'The installed PDF24 driver is not the classic PostScript driver.'
}
if (-not $printer) {
    Add-Printer -Name $name -DriverName $backend.DriverName -PortName $backend.PortName -Comment $comment
} else {
    $rename = $printer.Name -ne $name
    $updateBackend = $printer.DriverName -ne $backend.DriverName -or $printer.PortName -ne $backend.PortName
    if (($rename -or $updateBackend) -and (Get-PrintJob -PrinterName $printer.Name)) {
        throw "Wait for current $($printer.Name) jobs to finish, then retry."
    }
    if ($updateBackend) {
        Set-Printer -Name $printer.Name -DriverName $backend.DriverName -PortName $backend.PortName -Comment $comment
    }
    if ($rename) {
        Rename-Printer -Name $printer.Name -NewName $name
    }
}
$result = Get-Printer -Name $name
if ($result.DriverName -ne $backend.DriverName -or $result.PortName -ne $backend.PortName) {
    throw "Windows did not apply the PDF24 driver and port to $name."
}
$result | Select-Object Name, DriverName, PortName

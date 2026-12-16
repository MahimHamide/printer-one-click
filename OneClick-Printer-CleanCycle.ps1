# OneClick Epson L130 routine - no 12-second post-reconnect delay
# Windows 10/11 + Epson L130 USB + portable SumatraPDF
# Put print.pdf in this folder. Double-click the BAT file.

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

function Show-ErrorBox {
    param([string]$Message)
    [void][System.Windows.Forms.MessageBox]::Show(
        $Message,
        'Epson L130 Clean Cycle',
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Error
    )
}

function Find-SumatraPdf {
    # Use only the portable PDF reader stored beside this script.
    # Supported names include SumatraPDF.exe and SumatraPDF-3.6.1-64.exe.
    $found = @(
        Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter 'SumatraPDF*.exe' -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notmatch '(?i)-install\.exe$' }
    )
    if ($found.Count -eq 0) { return $null }

    $preferred = $found | Where-Object { $_.Name -ieq 'SumatraPDF.exe' } | Select-Object -First 1
    if ($preferred) { return $preferred.FullName }
    return ($found | Sort-Object Name | Select-Object -First 1).FullName
}

function Get-L130UsbDevices {
    # Get-PnpDevice -PresentOnly is the main USB disconnect/reconnect signal.
    try {
        $cmd = Get-Command 'Get-PnpDevice' -ErrorAction SilentlyContinue
        if ($cmd) {
            return @(
                Get-PnpDevice -PresentOnly -ErrorAction Stop |
                    Where-Object {
                        $_.FriendlyName -match '(?i)L130' -or
                        $_.InstanceId -match '(?i)L130'
                    }
            )
        }
    }
    catch { }
    return @()
}

function Quote-ProcessArgument {
    param([string]$Value)
    # Windows command-line quoting for paths and printer names containing spaces.
    if ($Value -notmatch '[\s"]') { return $Value }
    $escaped = $Value -replace '(\\*)"', '$1$1\"'
    $escaped = $escaped -replace '(\\+)$', '$1$1'
    return '"' + $escaped + '"'
}

function Send-PdfToPrinter {
    param(
        [string]$PdfPath,
        [string]$PrinterName,
        [ValidateSet('color', 'monochrome')][string]$Mode
    )

    $settings = "$Mode,fit"
    $printerArg = Quote-ProcessArgument $PrinterName
    $pdfArg = Quote-ProcessArgument $PdfPath
    $settingsArg = Quote-ProcessArgument $settings
    $arguments = "-print-to $printerArg -print-settings $settingsArg $pdfArg -silent"

    # Start-Process captures the native process exit code reliably. Older versions
    # of this routine treated a blank $LASTEXITCODE as a failure even when the Epson
    # driver had accepted the print job.
    $process = Start-Process -FilePath $script:SumatraPath -ArgumentList $arguments -PassThru -Wait -WindowStyle Hidden
    $exitCode = $process.ExitCode
    if ($null -ne $exitCode -and [int]$exitCode -ne 0) {
        $modeText = if ($Mode -eq 'color') { 'COLOUR' } else { 'GRAYSCALE' }
        $reason = switch ([int]$exitCode) {
            2 { 'The PDF could not be opened.' }
            3 { 'The PDF does not allow printing.' }
            4 { 'Windows could not find the selected printer.' }
            5 { 'The printer driver or device reported a failure.' }
            6 { 'Printing is blocked by a Windows policy.' }
            default { "SumatraPDF returned error code $exitCode." }
        }
        throw "$modeText print could not be submitted. $reason"
    }
}

function Set-Status {
    param([string]$Text, [string]$ManualButtonText = '')
    $script:StatusLabel.Text = $Text
    $script:ManualButton.Text = $ManualButtonText
    $script:ManualButton.Visible = -not [string]::IsNullOrWhiteSpace($ManualButtonText)
    $script:StatusForm.Refresh()
    [System.Windows.Forms.Application]::DoEvents()
}

try {
    # --- Find the PDF and SumatraPDF without opening any selection/confirmation dialogs. ---
    $script:SumatraPath = Find-SumatraPdf
    if (-not $script:SumatraPath) {
        throw "Portable SumatraPDF was not found in this folder. Copy SumatraPDF-3.6.1-64.exe (or SumatraPDF.exe) beside this script and the BAT file. Do not copy the installer version. No installation is required."
    }

    $pdfPath = Join-Path $PSScriptRoot 'print.pdf'
    if (-not (Test-Path -LiteralPath $pdfPath -PathType Leaf)) {
        $pdfs = @(Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.pdf' -ErrorAction SilentlyContinue)
        if ($pdfs.Count -eq 1) { $pdfPath = $pdfs[0].FullName }
        elseif ($pdfs.Count -eq 0) { throw "print.pdf was not found. Put your test PDF in the same folder as this script and name it print.pdf." }
        else { throw "More than one PDF was found. Keep only one PDF or name the required one print.pdf." }
    }

    # Find the Epson L130 queue. Prefer the default L130 queue, then USB-port L130.
    $allPrinters = @(Get-CimInstance -ClassName Win32_Printer -ErrorAction Stop)
    $l130Printers = @($allPrinters | Where-Object { $_.Name -match '(?i)L130' })
    if ($l130Printers.Count -eq 0) {
        throw "Windows could not find an installed Epson L130 printer. Check the USB cable and Epson driver."
    }
    $selectedPrinter = $l130Printers | Where-Object { $_.Default -eq $true } | Select-Object -First 1
    if (-not $selectedPrinter) { $selectedPrinter = $l130Printers | Where-Object { $_.PortName -match '(?i)^USB' } | Select-Object -First 1 }
    if (-not $selectedPrinter) { $selectedPrinter = $l130Printers | Select-Object -First 1 }
    $script:PrinterName = [string]$selectedPrinter.Name

    # Detect whether Windows exposes the L130 USB device as a present PnP device.
    $script:AutoUsbDetection = (@(Get-L130UsbDevices).Count -gt 0)

    # --- Small status window: no Yes/No confirmation. The script runs automatically. ---
    $script:StatusForm = New-Object System.Windows.Forms.Form
    $script:StatusForm.Text = 'OneClick Epson L130'
    $script:StatusForm.StartPosition = 'CenterScreen'
    $script:StatusForm.Size = New-Object System.Drawing.Size(570, 205)
    $script:StatusForm.MinimumSize = New-Object System.Drawing.Size(570, 205)
    $script:StatusForm.MaximumSize = New-Object System.Drawing.Size(570, 205)
    $script:StatusForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $script:StatusForm.MaximizeBox = $false
    $script:StatusForm.MinimizeBox = $true
    $script:StatusForm.TopMost = $true

    $heading = New-Object System.Windows.Forms.Label
    $heading.Text = 'EPSON L130 - AUTOMATIC PRINT CYCLE'
    $heading.Font = New-Object System.Drawing.Font('Segoe UI', 11, [System.Drawing.FontStyle]::Bold)
    $heading.Location = New-Object System.Drawing.Point(18, 16)
    $heading.Size = New-Object System.Drawing.Size(520, 25)
    $script:StatusForm.Controls.Add($heading)

    $script:StatusLabel = New-Object System.Windows.Forms.Label
    $script:StatusLabel.Text = 'Starting...'
    $script:StatusLabel.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $script:StatusLabel.Location = New-Object System.Drawing.Point(20, 52)
    $script:StatusLabel.Size = New-Object System.Drawing.Size(520, 72)
    $script:StatusLabel.AutoSize = $false
    $script:StatusLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
    $script:StatusForm.Controls.Add($script:StatusLabel)

    $script:ManualButton = New-Object System.Windows.Forms.Button
    $script:ManualButton.Text = 'Confirm'
    $script:ManualButton.Location = New-Object System.Drawing.Point(300, 132)
    $script:ManualButton.Size = New-Object System.Drawing.Size(160, 30)
    $script:ManualButton.Visible = $false
    $script:StatusForm.Controls.Add($script:ManualButton)

    $cancelButton = New-Object System.Windows.Forms.Button
    $cancelButton.Text = 'Cancel'
    $cancelButton.Location = New-Object System.Drawing.Point(465, 132)
    $cancelButton.Size = New-Object System.Drawing.Size(75, 30)
    $script:StatusForm.Controls.Add($cancelButton)

    $script:Cancelled = $false
    $script:ManualSignal = ''
    $script:ManualButton.Add_Click({ if ($script:ManualButton.Tag -eq 'CLOSE') { $script:ManualSignal = 'CLOSE' } else { $script:ManualSignal = $script:ManualButton.Tag } })
    $cancelButton.Add_Click({ $script:Cancelled = $true; $script:StatusForm.Close() })
    $script:StatusForm.Add_FormClosing({ if (-not $script:RoutineFinished) { $script:Cancelled = $true } })
    $script:RoutineFinished = $false
    $script:StatusForm.Show()
    Set-Status "Sending COLOUR print to $script:PrinterName ...`r`nPDF: $([System.IO.Path]::GetFileName($pdfPath))"
    [System.Windows.Forms.Application]::DoEvents()

    # --- Colour print starts immediately: no initial Continue/Cancel question. ---
    # After USB reconnection is confirmed by three consecutive checks, grayscale is sent immediately.
    Send-PdfToPrinter -PdfPath $pdfPath -PrinterName $script:PrinterName -Mode 'color'

    if ($script:AutoUsbDetection) {
        Set-Status "COLOUR print job submitted.`r`nWait for the colour page to come out, then turn the printer OFF using its power button. I am monitoring the USB connection automatically."
    }
    else {
        $script:ManualButton.Tag = 'OFF'
        Set-Status "COLOUR print job submitted.`r`nWait for the colour page to come out, then turn the printer OFF. Windows has not exposed the L130 USB device name, so use the on-screen confirmation button when it is OFF." 'I HAVE SWITCHED IT OFF'
    }

    $stage = 'WaitForOff'
    # Poll USB presence twice per second; three consecutive checks avoid reacting to a transient event.
    $pollIntervalMs = 500
    $lastPoll = [DateTime]::UtcNow.AddMilliseconds(-$pollIntervalMs)
    $noDeviceCount = 0
    $presentCount = 0
    $stageStarted = [DateTime]::UtcNow

    while ($script:StatusForm.Visible -and -not $script:Cancelled -and $stage -ne 'Complete') {
        [System.Windows.Forms.Application]::DoEvents()
        if ($script:Cancelled) { break }

        if ($script:ManualSignal -eq 'OFF' -and $stage -eq 'WaitForOff') {
            $script:ManualSignal = ''
            $stage = 'WaitForOn'
            $presentCount = 0
            $stageStarted = [DateTime]::UtcNow
            if (-not $script:AutoUsbDetection) { $script:ManualButton.Tag = 'ON' }
            Set-Status 'OFF confirmed. Now turn the Epson L130 ON using its power button. Wait for the power light to become steady.' $(if ($script:AutoUsbDetection) { '' } else { 'I HAVE SWITCHED IT ON' })
        }
        elseif ($script:ManualSignal -eq 'ON' -and $stage -eq 'WaitForOn') {
            $script:ManualSignal = ''
            Set-Status 'ON confirmed. Sending the GRAYSCALE / BLACK-AND-WHITE print now...'
            Send-PdfToPrinter -PdfPath $pdfPath -PrinterName $script:PrinterName -Mode 'monochrome'
            $stage = 'Complete'
            $script:RoutineFinished = $true
            Set-Status "COMPLETE! Both print jobs were submitted.`r`nColour + grayscale prints finished. You can close this window."
            $script:ManualButton.Tag = 'CLOSE'
            $script:ManualButton.Text = 'Close'
            $script:ManualButton.Visible = $true
        }

        if ([DateTime]::UtcNow -ge $lastPoll.AddMilliseconds($pollIntervalMs)) {
            $lastPoll = [DateTime]::UtcNow
            if ($stage -eq 'WaitForOff') {
                $devices = @(Get-L130UsbDevices)
                if ($devices.Count -gt 0) {
                    $presentCount = 0
                    $noDeviceCount = 0
                    # If the initial lookup missed it but it appears now, enable automatic monitoring.
                    if (-not $script:AutoUsbDetection) {
                        $script:AutoUsbDetection = $true
                        Set-Status "USB printer detected. Turn the printer OFF after the colour page has finished; I will detect the disconnect automatically."
                    }
                }
                else {
                    $noDeviceCount++
                    if ($noDeviceCount -ge 3 -and $script:AutoUsbDetection) {
                        $stage = 'WaitForOn'
                        $presentCount = 0
                        $stageStarted = [DateTime]::UtcNow
                        Set-Status 'PRINTER OFF DETECTED. Now turn the Epson L130 ON. I will detect its USB reconnection automatically.'
                    }
                }

                # If the device cannot be tracked, expose a manual fallback after 30 seconds.
                if (-not $script:AutoUsbDetection -and (([DateTime]::UtcNow - $stageStarted).TotalSeconds -ge 30)) {
                    $script:ManualButton.Tag = 'OFF'
                    if (-not $script:ManualButton.Visible) {
                        Set-Status 'Windows cannot monitor this printer USB device automatically. When you have switched the printer OFF, click the button below.' 'I HAVE SWITCHED IT OFF'
                    }
                }
                # If the device was trackable but did not disappear after 5 minutes, offer manual fallback.
                if ($script:AutoUsbDetection -and (([DateTime]::UtcNow - $stageStarted).TotalSeconds -ge 300) -and -not $script:ManualButton.Visible) {
                    $script:ManualButton.Tag = 'OFF'
                    Set-Status 'Windows has not reported a USB disconnect. Check that the printer is OFF, then use the manual fallback button.' 'I HAVE SWITCHED IT OFF'
                }
            }
            elseif ($stage -eq 'WaitForOn') {
                $devices = @(Get-L130UsbDevices)
                if ($devices.Count -gt 0) {
                    $presentCount++
                    if ($presentCount -ge 3) {
                        $script:ManualButton.Visible = $false
                        Set-Status 'PRINTER RECONNECTED. Sending the GRAYSCALE / BLACK-AND-WHITE print now...'
                        Send-PdfToPrinter -PdfPath $pdfPath -PrinterName $script:PrinterName -Mode 'monochrome'
                        $stage = 'Complete'
                        $script:RoutineFinished = $true
                        Set-Status "COMPLETE! Both print jobs were submitted.`r`nColour + grayscale prints finished. You can close this window."
                        $script:ManualButton.Tag = 'CLOSE'
                        $script:ManualButton.Text = 'Close'
                        $script:ManualButton.Visible = $true
                    }
                }
                else { $presentCount = 0 }

                # Manual fallback if automatic detection was unavailable or did not reconnect in time.
                if ((([DateTime]::UtcNow - $stageStarted).TotalSeconds -ge 300) -and -not $script:ManualButton.Visible) {
                    $script:ManualButton.Tag = 'ON'
                    Set-Status 'Windows has not confirmed the USB reconnection. Check that the printer is ON and ready, then use the manual fallback button.' 'I HAVE SWITCHED IT ON'
                }
            }
        }
        Start-Sleep -Milliseconds 150
    }

    if ($script:Cancelled) {
        $script:RoutineFinished = $true
        if ($script:StatusForm.Visible) { $script:StatusForm.Close() }
    }
    elseif ($stage -eq 'Complete') {
        # Keep completion visible until the user closes the status window.
        while ($script:StatusForm.Visible) {
            [System.Windows.Forms.Application]::DoEvents()
            if ($script:ManualSignal -eq 'CLOSE') { $script:StatusForm.Close(); break }
            Start-Sleep -Milliseconds 150
        }
    }
}
catch {
    Show-ErrorBox $_.Exception.Message
}
finally {
    if ($script:StatusForm -and $script:StatusForm.Visible) { $script:StatusForm.Close() }
}

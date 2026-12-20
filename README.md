# One-Click Epson L130 Colour & Grayscale Print Cycle

A Windows automation tool that prints the same PDF twice using an Epson L130 printer: first in colour, then in grayscale, with a manual or automatic USB power-cycle detection process in between.

## Features

- Automated colour printing.
- Automated grayscale / black-and-white printing.
- Epson L130 USB disconnect and reconnect monitoring.
- Manual confirmation fallback when automatic USB detection is unavailable.
- Automatic PDF and portable SumatraPDF detection.
- Simple graphical status window.
- No separate grayscale PDF required.

## Requirements

1. Windows 10 or Windows 11.
2. Epson L130 printer driver installed.
3. Epson L130 connected through USB.
4. Portable SumatraPDF executable.
5. A PDF document named `print.pdf`.

## Package Contents

| File | Description |
|---|---|
| `Start-Printer-CleanCycle.bat` | Double-click to start the routine. |
| `OneClick-Printer-CleanCycle.ps1` | Main PowerShell automation script. |
| `print.pdf` | PDF document used for printing. |
| `SumatraPDF-3.6.1-64.exe` | Portable PDF reader. |
| `SumatraPDF-settings.txt` | SumatraPDF configuration file. |

## Installation and Setup

1. Place the project files in the same folder.
2. Ensure the Epson L130 driver is installed.
3. Connect the printer using USB and switch it ON.
4. Make sure the portable SumatraPDF executable is in the project folder.
5. Place your PDF in the same folder and name it `print.pdf`.

**Important:** The script searches for `SumatraPDF*.exe` in its own folder. It does not search other folders for SumatraPDF.

If `print.pdf` is not found, the script can use another PDF only when exactly one PDF file is present in the folder.

## How to Use

1. Double-click `Start-Printer-CleanCycle.bat`.
2. The application identifies the installed Epson L130 printer and sends the colour print job.
3. Wait until the colour page has physically printed.
4. Switch OFF the Epson L130 using its power button.
5. The application monitors the USB connection and detects the printer disconnecting. If automatic detection is unavailable, use the on-screen **I HAVE SWITCHED IT OFF** button.
6. Switch ON the printer using its power button.
7. Wait until the power light becomes steady.
8. The application detects USB reconnection and automatically sends the grayscale print job. If automatic detection is unavailable, use the **I HAVE SWITCHED IT ON** button.

When both print jobs have been submitted, the status window displays **COMPLETE!**

## How Grayscale Printing Works

The application uses SumatraPDF's monochrome print setting to send the original PDF a second time.

- First print: Colour.
- Second print: Grayscale / black-and-white.
- No separate grayscale PDF is required.

The actual grayscale output depends on the installed Epson printer driver and its settings. Check the first grayscale result to confirm that the driver honours the monochrome request.

**Ink consumption:** Grayscale printing does not guarantee that only black ink will be used. The printer may use colour inks to produce gray or black shades depending on paper type and print-quality settings.

## USB Detection

The application attempts to monitor the Epson L130 USB device using Windows Plug and Play information.

- Automatic detection is used when Windows exposes the printer device.
- Manual confirmation is available when automatic detection is unavailable or does not respond.
- The script checks for USB disconnection and reconnection before proceeding to the next print stage.

## Important Safety Notes

- Always use the printer's POWER button.
- Do not unplug the printer while it is powered ON.
- Do not switch off the printer before the colour page has finished printing.
- Wait until the power indicator becomes steady after switching the printer ON.
- Check the grayscale output to ensure the installed driver supports the requested mode.

## Important: This Is Not Print-Head Cleaning

Despite the project name, this routine does not execute Epson's print-head cleaning function.

For actual print-head maintenance, use the Epson printer driver's **Maintenance → Nozzle Check / Head Cleaning** options or the printer's documented procedure.

Run head cleaning only when print quality declines, as it consumes ink.

## License and Usage

This project is provided as a Windows printer automation utility. Check the licensing terms of bundled third-party software before redistributing it.

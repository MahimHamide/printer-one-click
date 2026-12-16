ONE-CLICK EPSON L130 COLOUR + POWER-CYCLE + GRAYSCALE ROUTINE

Package files
- Start-Printer-CleanCycle.bat: double-click this to start the routine.
- OneClick-Printer-CleanCycle.ps1: PowerShell script.

Requirements
1. Windows 10 or Windows 11.
2. Epson L130 driver installed and the printer connected by USB.
3. SumatraPDF portable EXE (no installation required).

SumatraPDF portable setup
- Extract SumatraPDF-3.6.1-64.zip.
- The extracted file SumatraPDF-3.6.1-64.exe is the portable app; double-clicking it opens SumatraPDF without installing it.
- The launcher now searches D:\Downloads\SumatraPDF* and your Windows Downloads folder automatically. It also checks the folder containing this script.

How to use
1. Double-click Start-Printer-CleanCycle.bat.
3. The script sends the colour print.
4. Wait for the colour page to physically print. Switch the L130 OFF with its power button, then click OK.
5. The script tries to detect USB disconnect/offline. If Windows/driver does not expose the state, it asks you to confirm manually.
6. Switch the L130 ON with its power button, wait for the power light to become steady, and click OK.
7. The script waits for USB reconnect/online status
8. The same PDF is sent using SumatraPDF's monochrome print setting.

Important
- You do NOT need a separate grayscale PDF. SumatraPDF sends the original PDF once in colour and once with the monochrome driver setting.
- Epson's L130 guide says to choose Color > Grayscale in the Windows driver for black/shades of gray. The script requests this mode automatically; check the first grayscale result to confirm the installed Epson driver honours it.
- The L130 may use colour inks to create gray/black depending on paper type and print-quality settings. Grayscale does not guarantee that only black ink is consumed.
- Automatic USB power-state detection depends on how the specific driver exposes the USB device
- This routine does not run print-head cleaning. For actual cleaning, use the Epson driver Maintenance > Nozzle Check / Head Cleaning, or the printer's documented button procedure. Run cleaning only when print quality declines; it consumes ink.
- Use the printer POWER button. Do not unplug the printer while its power is on.

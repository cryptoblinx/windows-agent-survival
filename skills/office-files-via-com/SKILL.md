---
name: office-files-via-com
description: Use when an agent must recalculate or verify an .xlsx, or build, preview or export a .docx on a Windows machine that has Microsoft Office but no LibreOffice, or when `recalc.py` fails for lack of LibreOffice, openpyxl shows empty formula values, Word's PDF export hangs, or a Word table splits across pages.
---

# Excel and Word through COM

## The trap

Common office-file helpers assume LibreOffice. On a Windows PC with Microsoft Office and no LibreOffice they fail. Files written by openpyxl have formulas but no cached values, so reading them back shows `None`. Word's COM `SaveAs2` or `ExportAsFixedFormat` to PDF or XPS can hang forever in a hidden instance, waiting on a dialog nobody can see.

## Do this instead

**Excel: recalculate, then read values elsewhere.**

```powershell
$xl = New-Object -ComObject Excel.Application
$xl.Visible = $false; $xl.DisplayAlerts = $false
try {
  $wb = $xl.Workbooks.Open("C:\full\path\file.xlsx")
  $xl.CalculateFull(); $wb.Save(); $wb.Close($false)
} finally {
  $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl)
}
```

Then `openpyxl.load_workbook(path, data_only=True)` and scan every cell for `#NAME?`, `#VALUE!`, `#REF!`, `#DIV/0!`, `#N/A`. A clean recalc only proves the formulas evaluate. To prove they are right, copy the workbook, add edge-case inputs, recalc the copies the same way and assert every expected number.

Gotchas:
- Excel stores cross-sheet list validations as x14 extensions. openpyxl warns when reading and drops them if you re-save with it.
- A SUMIFS over a range that includes its own column is a circular reference even when the criteria exclude the row. Keep such amounts as inputs.
- Avoid `TEXT()` with date codes: a localised Excel reads its own locale's codes. Store real dates and use number formats.
- Replace a file you delivered only after its hash still matches what you delivered, so you never overwrite the user's edits.

**Word: render instead of exporting.**

1. Building: with no docx libraries installed, a hand-written OOXML zip works. Validate it first with lxml.
2. Try the PDF export inside a job with a timeout, and on timeout kill only the Word process IDs that did not exist before you started, never the user's own Word:

```powershell
$before = (Get-Process WINWORD -EA 0).Id
$job = Start-Job { <# open doc, ExportAsFixedFormat(path, 17) #> }
if (-not (Wait-Job $job -Timeout 90)) {
  Get-Process WINWORD -EA 0 | Where-Object { $_.Id -notin $before } | Stop-Process
}
```

3. If that hangs, render pages: `$doc.ActiveWindow.View.Type = 3; $doc.Repaginate()`, then for each `$doc.ActiveWindow.Panes(1).Pages.Item($i).EnhMetaFileBits`, load it as `System.Drawing.Imaging.Metafile`, draw on a white bitmap (about 1488x2105), save PNG and look at it.
4. Split signature or total rows across pages: set `keepNext` on every row's paragraphs but the last, plus `cantSplit`.
5. Previews lie in small ways: 0.5 pt borders vanish at low resolution, and `NUMPAGES` can show a stale total.

## How to check

For Excel, assert hand-computed values on known rows. For Word, open the rendered PNGs; do not trust the file just because it opened.

## Memory

No LibreOffice: Excel COM plus openpyxl `data_only` for recalc; Word PDF export in a timed job, else render pages from `EnhMetaFileBits`.

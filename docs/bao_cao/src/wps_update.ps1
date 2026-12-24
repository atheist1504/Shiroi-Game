param([string]$In, [string]$OutDocx, [string]$OutPdf)
$w = New-Object -ComObject KWps.Application
$w.Visible = $false
try { $w.DisplayAlerts = 0 } catch {}
$d = $w.Documents.Open($In)
try {
  $n = $d.TablesOfContents.Count
  for ($i = 1; $i -le $n; $i++) { $d.TablesOfContents.Item($i).Update() }
  $d.Fields.Update() | Out-Null
  $n2 = $d.TablesOfContents.Count
  for ($i = 1; $i -le $n2; $i++) { $d.TablesOfContents.Item($i).Update() }
  "toc=$n pages=" + $d.ComputeStatistics(2)
  if ($OutDocx) { $d.SaveAs2($OutDocx, 16) }
  if ($OutPdf) { $d.ExportAsFixedFormat($OutPdf, 17) }
} finally {
  $d.Close(0)
  $w.Quit()
}

param([string[]]$Files)
$bad = 0
foreach ($f in $Files) {
  $t = $null; $e = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile($f, [ref]$t, [ref]$e)
  if ($e.Count) { $bad++; foreach ($x in $e) { "{0}:{1}: {2}" -f $f, $x.Extent.StartLineNumber, $x.Message } } else { "OK $f" }
}
exit $bad

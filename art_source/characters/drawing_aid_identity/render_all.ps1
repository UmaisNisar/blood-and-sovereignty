# Renders and checks every M14 identity sheet (run from the project root, $env:GODOT_BIN set).
$names = "factor","ida","hanne","bram","lamplighter","fishwife","shift_dockhand_a","shift_dockhand_b",
         "captive_seamstress","captive_dockhand_a","captive_dockhand_b","captive_sailor","captive_older_man"
$fail = 0
foreach ($n in $names) {
  foreach ($k in "idle","walk","gesture","startle") {
    $in = "res://art_source/characters/$n/${n}_$k.txt"; $out = "res://assets/characters/$n/${n}_$k.png"
    & $env:GODOT_BIN --headless --path . -s res://tools/art/render_pixel_map.gd -- --in=$in --out=$out *> $null
    if ($LASTEXITCODE -ne 0) { Write-Output "RENDER FAIL $n $k"; $fail = 1; continue }
    $r = & $env:GODOT_BIN --headless --path . -s res://tools/art/check_asset.gd -- --in=$out --size=32x32 --baseline=31 2>&1
    if ($LASTEXITCODE -ne 0) { Write-Output "CHECK FAIL $n $k"; $r | Select-String "FAIL|row" | Write-Output; $fail = 1 }
    else { Write-Output "ok $n $k" }
  }
}
foreach ($p in "factor_angry","factor_startled","factor_grim","hanne_grim","hanne_warm","hanne_afraid","bram_afraid","bram_warm","bram_angry","bram_grim","bram_startled","ida_sly","ida_afraid") {
  $out = "res://assets/portraits/portrait_$p.png"
  & $env:GODOT_BIN --headless --path . -s res://tools/art/render_pixel_map.gd -- --in=res://art_source/portraits/portrait_$p.txt --out=$out *> $null
  $r = & $env:GODOT_BIN --headless --path . -s res://tools/art/check_asset.gd -- --in=$out --size=64x64 2>&1
  if ($LASTEXITCODE -ne 0) { Write-Output "CHECK FAIL $p"; $r | Select-String "FAIL" | Write-Output; $fail = 1 } else { Write-Output "ok $p" }
}
exit $fail

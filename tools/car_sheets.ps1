# Planches de rendu par zone (Windows, System.Drawing) : une carte par voiture, nom et rareté.
# Usage : powershell -File tools/car_sheets.ps1 -Roster src/shared/Config/CarRosterExt.luau -Renders assets/renders/carmesh -Out assets/renders/carmesh
param(
    [string]$Roster = "src/shared/Config/CarRosterExt.luau",
    [string]$Renders = "assets/renders/carmesh",
    [string]$Out = "assets/renders/carmesh"
)
Add-Type -AssemblyName System.Drawing
$titles = @{ 1 = "Canyon du désert"; 2 = "Vallée de glace"; 3 = "Terres du volcan"; 4 = "Forêt des champignons";
             5 = "Pays des bonbons"; 6 = "Ruines oubliées"; 7 = "Nuit étoilée"; 8 = "Temple céleste" }
$rcol = @{ Common = @(150, 156, 168); Uncommon = @(70, 190, 90); Rare = @(60, 140, 240); Epic = @(160, 80, 230);
           Legendary = @(250, 170, 30); Mythic = @(240, 60, 90); Secret = @(30, 30, 36); Divine = @(250, 210, 80) }
$rname = @{ Common = "Commun"; Uncommon = "Peu commun"; Rare = "Rare"; Epic = "Épique"; Legendary = "Légendaire";
            Mythic = "Mythique"; Secret = "Secret"; Divine = "Divin" }
$cars = @()
foreach ($line in Get-Content -Encoding UTF8 $Roster) {
    if ($line -match '^\s*\{ "([^"]+)", "([^"]+)", "([^"]+)", (\d+),') {
        $cars += [pscustomobject]@{ id = $Matches[1]; name = $Matches[2]; rarity = $Matches[3]; zone = [int]$Matches[4] }
    }
}
$fTitle = New-Object System.Drawing.Font("Segoe UI", 30, [System.Drawing.FontStyle]::Bold)
$fName = New-Object System.Drawing.Font("Segoe UI", 17, [System.Drawing.FontStyle]::Bold)
$fTag = New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Bold)
$center = New-Object System.Drawing.StringFormat
$center.Alignment = "Center"; $center.LineAlignment = "Center"
foreach ($z in ($cars | Select-Object -ExpandProperty zone -Unique | Sort-Object)) {
    $lst = @($cars | Where-Object { $_.zone -eq $z })
    $cols = 5; $rows = [math]::Ceiling($lst.Count / $cols)
    $cw = 380; $ch = 340
    $W = $cols * $cw + 40; $H = $rows * $ch + 110
    $bmp = New-Object System.Drawing.Bitmap($W, $H)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = "AntiAlias"; $g.TextRenderingHint = "AntiAlias"; $g.InterpolationMode = "HighQualityBicubic"
    $g.Clear([System.Drawing.Color]::FromArgb(240, 242, 247))
    $g.DrawString(("ZONE {0} - {1} : 10 nouvelles voitures" -f $z, $titles[$z].ToUpper()), $fTitle, [System.Drawing.Brushes]::Black, ([System.Drawing.RectangleF]::new(0, 10, $W, 80)), $center)
    for ($i = 0; $i -lt $lst.Count; $i++) {
        $c = $lst[$i]
        $x0 = 20 + ($i % $cols) * $cw; $y0 = 95 + [math]::Floor($i / $cols) * $ch
        $rc = $rcol[$c.rarity]; $col = [System.Drawing.Color]::FromArgb($rc[0], $rc[1], $rc[2])
        $g.FillRectangle([System.Drawing.Brushes]::White, $x0 + 6, $y0 + 6, $cw - 12, $ch - 12)
        $g.DrawRectangle((New-Object System.Drawing.Pen($col, 4)), $x0 + 6, $y0 + 6, $cw - 12, $ch - 12)
        $p = Join-Path $Renders ($c.id + ".png")
        if (Test-Path $p) {
            $im = [System.Drawing.Image]::FromFile((Resolve-Path $p))
            $s = [math]::Min(($cw - 28) / $im.Width, ($ch - 90) / $im.Height)
            $w2 = [int]($im.Width * $s); $h2 = [int]($im.Height * $s)
            $g.DrawImage($im, [int]($x0 + ($cw - $w2) / 2), $y0 + 14, $w2, $h2)
            $im.Dispose()
        }
        $g.DrawString($c.name.ToUpper(), $fName, [System.Drawing.Brushes]::Black, ([System.Drawing.RectangleF]::new($x0, $y0 + $ch - 78, $cw, 30)), $center)
        $label = $rname[$c.rarity]; $tw = 30 + 10 * $label.Length
        $g.FillRectangle((New-Object System.Drawing.SolidBrush($col)), [int]($x0 + $cw / 2 - $tw / 2), $y0 + $ch - 44, $tw, 26)
        $g.DrawString($label, $fTag, [System.Drawing.Brushes]::White, ([System.Drawing.RectangleF]::new($x0, $y0 + $ch - 44, $cw, 26)), $center)
    }
    $path = Join-Path $Out ("planche_nouvelles_zone_{0}.jpg" -f $z)
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Jpeg)
    $g.Dispose(); $bmp.Dispose()
    Write-Output $path
}

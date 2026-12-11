$ErrorActionPreference = 'Stop'
$job = 'LauwensXander-BPvoorstel'
$repo = Split-Path -Parent $PSScriptRoot
$output = Join-Path $repo 'output'
$build = Join-Path $output 'voorstel-build'
$buildSource = Join-Path $build 'voorstel'
$buildGraphics = Join-Path $build 'graphics'

# Build in output/ so the copy of the class can point to the bundled Fira fonts.
New-Item -ItemType Directory -Force -Path $buildSource, $buildGraphics | Out-Null
foreach ($file in @("$job.tex", 'voorstel-inhoud.tex', 'voorstel.bib')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $buildSource -Force
}
Copy-Item -LiteralPath (Join-Path $repo 'graphics/HOGENT_Logo_Pos_rgb.png') -Destination $buildGraphics -Force

$class = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $PSScriptRoot 'hogent-article.cls')
$class = $class.Replace('\setmathfont{Fira Math}', '\setmathfont{FiraMath-Regular.otf}[Path=../../../fonts/FiraMath/]')
$class = $class.Replace('\setmonofont{Fira Code}', '\setmonofont{FiraCode-Regular.otf}[Path=../../../fonts/FiraCode/,BoldFont=FiraCode-Bold.otf]')
[IO.File]::WriteAllText((Join-Path $buildSource 'hogent-article.cls'), $class)

Push-Location -LiteralPath $buildSource
try {
    for ($pass = 1; $pass -le 3; $pass++) {
        & xelatex -halt-on-error -interaction=nonstopmode "$job.tex"
        if ($LASTEXITCODE -ne 0) {
            throw "XeLaTeX failed on pass $pass. See $buildSource\$job.log."
        }

        if ($pass -eq 1) {
            & biber $job
            if ($LASTEXITCODE -ne 0) {
                throw "Biber failed. See $buildSource\$job.blg."
            }
        }
    }

    Copy-Item -LiteralPath "$job.pdf" -Destination $output -Force
    Write-Host "Built $output\$job.pdf"
}
finally {
    Pop-Location
}

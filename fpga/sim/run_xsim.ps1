param(
    [string]$VivadoBin = "",
    [string]$TestbenchDirectory = ""
)

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$rtlDirectory = Join-Path $repoRoot "fpga\rtl"
if (-not $TestbenchDirectory) {
    $TestbenchDirectory = Join-Path $PSScriptRoot "tb"
}
if (-not $VivadoBin) {
    $VivadoBin = (Get-Command xvlog -ErrorAction Stop).Source | Split-Path
}
$xvlog = Join-Path $VivadoBin "xvlog.bat"
$xelab = Join-Path $VivadoBin "xelab.bat"
$xsim = Join-Path $VivadoBin "xsim.bat"
foreach ($tool in @($xvlog, $xelab, $xsim)) {
    if (-not (Test-Path -LiteralPath $tool)) { throw "Vivado simulator tool missing: $tool" }
}

$buildRoot = Join-Path $repoRoot "build\xsim"
New-Item -ItemType Directory -Force -Path $buildRoot | Out-Null
$rtlFiles = @(Get-ChildItem -LiteralPath $rtlDirectory -Filter "*.v" | ForEach-Object FullName)
$tests = @(Get-ChildItem -LiteralPath $TestbenchDirectory -Filter "*.v" | Sort-Object Name)

foreach ($test in $tests) {
    $module = [regex]::Match((Get-Content -Raw -LiteralPath $test.FullName), '(?m)^\s*module\s+(\w+)').Groups[1].Value
    if (-not $module) { throw "Could not find testbench module in $($test.Name)" }
    $runDir = Join-Path $buildRoot ([IO.Path]::GetFileNameWithoutExtension($test.Name))
    New-Item -ItemType Directory -Force -Path $runDir | Out-Null
    Push-Location $runDir
    try {
        & $xvlog -nolog @rtlFiles $test.FullName
        if ($LASTEXITCODE -ne 0) { throw "xvlog failed for $($test.Name)" }
        $snapshot = "snapshot_$module"
        & $xelab -nolog $module -s $snapshot
        if ($LASTEXITCODE -ne 0) { throw "xelab failed for $($test.Name)" }
        & $xsim -nolog $snapshot -runall
        if ($LASTEXITCODE -ne 0) { throw "xsim failed for $($test.Name)" }
    } finally {
        Pop-Location
    }
}

Write-Host "All $($tests.Count) testbench files completed. Review each xsim log for PASS/FAIL output."

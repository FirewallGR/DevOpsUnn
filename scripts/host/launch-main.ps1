$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $PSScriptRoot) { $root = "C:\Users\sskam\Desktop\devops" }
$cloudInit = Join-Path $root "scripts\host\cloud-init.yaml"

function Find-Multipass {
  $cmd = Get-Command multipass -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $candidates = @(
    "$env:ProgramFiles\Multipass\bin\multipass.exe",
    "$env:ProgramFiles\Canonical Group Limited\Multipass\bin\multipass.exe",
    "$env:LOCALAPPDATA\Programs\Multipass\bin\multipass.exe"
  )
  foreach ($p in $candidates) {
    if (Test-Path $p) { return $p }
  }
  throw "multipass not found. Install Canonical.Multipass and reopen the terminal."
}

$mp = Find-Multipass
Write-Host "Using $mp"
& $mp version
$list = & $mp list
if ($list -match "course-main") {
  Write-Host "course-main already exists"
} else {
  & $mp launch 24.04 -n course-main -c 4 -m 8G -d 40G --cloud-init $cloudInit
}
& $mp info course-main

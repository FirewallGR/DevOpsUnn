$ErrorActionPreference = "Stop"
$wslDir = "C:\Users\sskam\WSL"
$tar = Join-Path $wslDir "ubuntu-noble-wsl-amd64-24.04lts.rootfs.tar.gz"
$mainDir = Join-Path $wslDir "course-main"
$pub = "$env:USERPROFILE\.ssh\id_ed25519.pub"

if (-not (Test-Path $tar)) { throw "Rootfs not found: $tar" }
New-Item -ItemType Directory -Force -Path $mainDir | Out-Null

$existing = wsl -l -q
if ($existing -notcontains "course-main") {
  Write-Host "Importing course-main..."
  wsl --import course-main $mainDir $tar --version 2
}

Copy-Item $pub "\\wsl$\course-main\root\id_ed25519.pub" -Force
wsl -d course-main -u root -- bash -lc "sed -i 's/\r$//' /root/id_ed25519.pub; chmod +x /root/wsl-init.sh 2>/dev/null || true"
Write-Host "Imported. Next: copy wsl-init.sh and run it as root."

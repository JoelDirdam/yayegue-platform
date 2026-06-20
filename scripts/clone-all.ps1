# Clona los 3 repos de Yayegue como carpetas hermanas.
# Uso: .\clone-all.ps1 -TargetDir "D:\dev" -Org "tu-org"

param(
    [string]$TargetDir = (Split-Path (Split-Path $PSScriptRoot)),
    [string]$Org = "TU_ORG"
)

$repos = @(
    @{ Name = "yayegue-api";      Url = "https://github.com/$Org/yayegue-api.git" },
    @{ Name = "yayegue-app";      Url = "https://github.com/$Org/yayegue-app.git" },
    @{ Name = "yayegue-platform"; Url = "https://github.com/$Org/yayegue-platform.git" }
)

foreach ($repo in $repos) {
    $path = Join-Path $TargetDir $repo.Name
    if (Test-Path $path) {
        Write-Host "SKIP: $($repo.Name) ya existe en $path"
        continue
    }
    Write-Host "Clonando $($repo.Name)..."
    git clone $repo.Url $path
}

Write-Host ""
Write-Host "Listo. Abre en Cursor:"
Write-Host "  $(Join-Path $TargetDir 'yayegue-platform\yayegue.code-workspace')"

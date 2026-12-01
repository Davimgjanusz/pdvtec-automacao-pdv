# Restaura a instalacao do PDV a partir do ultimo backup gerado.
# Uso: .\rollback-pdv.ps1
$ErrorActionPreference = "Stop"

$ServicoPdv = if ($env:PDV_SERVICE_NAME) { $env:PDV_SERVICE_NAME } else { "pdv-servico" }
$DestinoDir = if ($env:PDV_DIR) { $env:PDV_DIR } else { "C:\pdvtec\pdv" }
$BackupDir = if ($env:PDV_BACKUP_DIR) { $env:PDV_BACKUP_DIR } else { "C:\pdvtec\backups" }
$UltimoBackup = Join-Path $BackupDir "ultimo_backup.zip"

if (-not (Test-Path $UltimoBackup)) {
    Write-Error "ERRO: Nenhum backup encontrado em $UltimoBackup para rollback."
    exit 1
}

Write-Host "Executando rollback a partir de $UltimoBackup..."

$servico = Get-Service -Name $ServicoPdv -ErrorAction SilentlyContinue
if ($servico -and $servico.Status -eq "Running") {
    Stop-Service -Name $ServicoPdv -Force -ErrorAction SilentlyContinue
}

# Limpa a instalacao corrente antes de reextrair o backup.
if (Test-Path $DestinoDir) {
    Remove-Item -Path "$DestinoDir\*" -Recurse -Force
} else {
    New-Item -ItemType Directory -Force -Path $DestinoDir | Out-Null
}

Expand-Archive -Path $UltimoBackup -DestinationPath $DestinoDir -Force

if ($servico) {
    Start-Service -Name $ServicoPdv -ErrorAction SilentlyContinue
}

Write-Host "Rollback concluído com sucesso."

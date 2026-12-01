# Gera um backup compactado da instalacao do PDV antes de qualquer atualizacao.
# Uso: .\backup-pdv.ps1 -Versao "1.0.0"
param(
    [string]$Versao = "sem-versao"
)

$ErrorActionPreference = "Stop"

$OrigemDir = if ($env:PDV_DIR) { $env:PDV_DIR } else { "C:\pdvtec\pdv" }
$BackupDir = if ($env:PDV_BACKUP_DIR) { $env:PDV_BACKUP_DIR } else { "C:\pdvtec\backups" }
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$ArquivoBackup = Join-Path $BackupDir "backup_pdv_${Versao}_${Timestamp}.zip"
$UltimoBackup = Join-Path $BackupDir "ultimo_backup.zip"

New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

if (-not (Test-Path $OrigemDir)) {
    Write-Error "ERRO: Diretório de origem não encontrado: $OrigemDir"
    exit 1
}

Compress-Archive -Path "$OrigemDir\*" -DestinationPath $ArquivoBackup -Force

# Copia fixa que aponta sempre para o backup mais recente (usada no rollback).
Copy-Item -Path $ArquivoBackup -Destination $UltimoBackup -Force

Write-Host "Backup concluído com sucesso: $ArquivoBackup"

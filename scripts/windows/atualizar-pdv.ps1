# Aplica a versao informada do pacote do PDV no diretorio de instalacao.
# Uso: .\atualizar-pdv.ps1 -Versao "1.0.0"
param(
    [Parameter(Mandatory = $true)]
    [string]$Versao
)

$ErrorActionPreference = "Stop"

$ServicoPdv = if ($env:PDV_SERVICE_NAME) { $env:PDV_SERVICE_NAME } else { "pdv-servico" }
$DestinoDir = if ($env:PDV_DIR) { $env:PDV_DIR } else { "C:\pdvtec\pdv" }
$PacoteOrigem = if ($env:PDV_PACOTE_PATH) { $env:PDV_PACOTE_PATH } else { "C:\pdvtec\pacotes" }

Write-Host "Iniciando atualização do PDV para a versão $Versao..."

# Para o servico apenas se ele existir e estiver em execucao.
$servico = Get-Service -Name $ServicoPdv -ErrorAction SilentlyContinue
if ($servico -and $servico.Status -eq "Running") {
    Stop-Service -Name $ServicoPdv -Force
}

New-Item -ItemType Directory -Force -Path $DestinoDir | Out-Null

$PastaVersao = Join-Path $PacoteOrigem $Versao
if (Test-Path $PastaVersao) {
    Copy-Item -Path "$PastaVersao\*" -Destination $DestinoDir -Recurse -Force
}

# Registra a versao aplicada; o healthcheck depende deste arquivo.
Set-Content -Path (Join-Path $DestinoDir "VERSAO_ATUAL.txt") -Value $Versao -Encoding UTF8

if ($servico) {
    Start-Service -Name $ServicoPdv
}

Write-Host "Atualização para a versão $Versao aplicada em $DestinoDir."

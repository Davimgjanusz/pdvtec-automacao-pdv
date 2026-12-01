# Verifica se o PDV esta saudavel apos uma atualizacao ou rollback.
# Uso: .\healthcheck-pdv.ps1
$ErrorActionPreference = "Stop"

$ServicoPdv = if ($env:PDV_SERVICE_NAME) { $env:PDV_SERVICE_NAME } else { "pdv-servico" }
$DestinoDir = if ($env:PDV_DIR) { $env:PDV_DIR } else { "C:\pdvtec\pdv" }
$ArquivoVersao = Join-Path $DestinoDir "VERSAO_ATUAL.txt"

# 1) A versao aplicada precisa estar registrada no diretorio de instalacao.
if (-not (Test-Path $ArquivoVersao)) {
    Write-Error "ERRO: Arquivo VERSAO_ATUAL.txt não encontrado em $DestinoDir."
    exit 1
}

# 2) Se o servico existir no host, ele precisa estar em execucao.
$servico = Get-Service -Name $ServicoPdv -ErrorAction SilentlyContinue
if ($servico -and $servico.Status -ne "Running") {
    Write-Error "ERRO: Serviço $ServicoPdv não está ativo após a atualização."
    exit 1
}

$versaoAtiva = (Get-Content -Path $ArquivoVersao -Raw).Trim()
Write-Host "Healthcheck aprovado. Versão ativa: $versaoAtiva"

#!/usr/bin/env bash
# Aplica a versao informada do pacote do PDV no diretorio de instalacao.
# Uso: ./atualizar-pdv.sh <versao>
set -euo pipefail

VERSAO="${1:-}"
SERVICO_PDV="${PDV_SERVICE_NAME:-pdv-servico}"
DESTINO_DIR="${PDV_DIR:-/opt/pdvtec/pdv}"
PACOTE_ORIGEM="${PDV_PACOTE_PATH:-/opt/pdvtec/pacotes}"

if [ -z "${VERSAO}" ]; then
  echo "ERRO: Informe a versão do pacote como primeiro argumento." >&2
  exit 1
fi

echo "Iniciando atualização do PDV para a versão ${VERSAO}..."

# Para o servico apenas se ele estiver ativo neste momento.
if systemctl is-active --quiet "${SERVICO_PDV}" 2>/dev/null; then
  systemctl stop "${SERVICO_PDV}"
fi

mkdir -p "${DESTINO_DIR}"
if [ -d "${PACOTE_ORIGEM}/${VERSAO}" ]; then
  cp -a "${PACOTE_ORIGEM}/${VERSAO}/." "${DESTINO_DIR}/"
fi

# Registra a versao aplicada; o healthcheck depende deste arquivo.
echo "${VERSAO}" > "${DESTINO_DIR}/VERSAO_ATUAL.txt"

if systemctl list-unit-files "${SERVICO_PDV}.service" >/dev/null 2>&1; then
  systemctl start "${SERVICO_PDV}"
fi

echo "Atualização para a versão ${VERSAO} aplicada em ${DESTINO_DIR}."

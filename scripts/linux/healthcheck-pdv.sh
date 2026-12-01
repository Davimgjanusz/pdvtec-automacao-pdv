#!/usr/bin/env bash
# Verifica se o PDV esta saudavel apos uma atualizacao ou rollback.
# Uso: ./healthcheck-pdv.sh
set -euo pipefail

SERVICO_PDV="${PDV_SERVICE_NAME:-pdv-servico}"
DESTINO_DIR="${PDV_DIR:-/opt/pdvtec/pdv}"

# 1) A versao aplicada precisa estar registrada no diretorio de instalacao.
if [ ! -f "${DESTINO_DIR}/VERSAO_ATUAL.txt" ]; then
  echo "ERRO: Arquivo VERSAO_ATUAL.txt não encontrado em ${DESTINO_DIR}." >&2
  exit 1
fi

# 2) Se o servico existir no host, ele precisa estar ativo.
if systemctl list-unit-files "${SERVICO_PDV}.service" >/dev/null 2>&1; then
  if ! systemctl is-active --quiet "${SERVICO_PDV}"; then
    echo "ERRO: Serviço ${SERVICO_PDV} não está ativo após a atualização." >&2
    exit 1
  fi
fi

echo "Healthcheck aprovado. Versão ativa: $(cat "${DESTINO_DIR}/VERSAO_ATUAL.txt")"

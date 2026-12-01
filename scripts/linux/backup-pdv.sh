#!/usr/bin/env bash
# Gera um backup compactado da instalacao do PDV antes de qualquer atualizacao.
# Uso: ./backup-pdv.sh <versao>
set -euo pipefail

VERSAO="${1:-sem-versao}"
ORIGEM_DIR="${PDV_DIR:-/opt/pdvtec/pdv}"
BACKUP_DIR="${PDV_BACKUP_DIR:-/opt/pdvtec/backups}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
ARQUIVO_BACKUP="${BACKUP_DIR}/backup_pdv_${VERSAO}_${TIMESTAMP}.tar.gz"

mkdir -p "${BACKUP_DIR}"

if [ ! -d "${ORIGEM_DIR}" ]; then
  echo "ERRO: Diretório de origem não encontrado: ${ORIGEM_DIR}" >&2
  exit 1
fi

# Compacta o diretorio do PDV preservando o nome da pasta na raiz do pacote.
tar -czf "${ARQUIVO_BACKUP}" -C "$(dirname "${ORIGEM_DIR}")" "$(basename "${ORIGEM_DIR}")"

# Link simbolico que aponta sempre para o backup mais recente (usado no rollback).
ln -sfn "${ARQUIVO_BACKUP}" "${BACKUP_DIR}/ultimo_backup.tar.gz"

echo "Backup concluído com sucesso: ${ARQUIVO_BACKUP}"

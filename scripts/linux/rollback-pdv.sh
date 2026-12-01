#!/usr/bin/env bash
# Restaura a instalacao do PDV a partir do ultimo backup gerado.
# Uso: ./rollback-pdv.sh
set -euo pipefail

SERVICO_PDV="${PDV_SERVICE_NAME:-pdv-servico}"
DESTINO_DIR="${PDV_DIR:-/opt/pdvtec/pdv}"
BACKUP_DIR="${PDV_BACKUP_DIR:-/opt/pdvtec/backups}"
ULTIMO_BACKUP="${BACKUP_DIR}/ultimo_backup.tar.gz"

# O ponteiro pode ser um link simbolico (padrao) ou um arquivo comum.
if [ ! -L "${ULTIMO_BACKUP}" ] && [ ! -f "${ULTIMO_BACKUP}" ]; then
  echo "ERRO: Nenhum backup encontrado em ${ULTIMO_BACKUP} para rollback." >&2
  exit 1
fi

echo "Executando rollback a partir de ${ULTIMO_BACKUP}..."

if systemctl is-active --quiet "${SERVICO_PDV}" 2>/dev/null; then
  systemctl stop "${SERVICO_PDV}" || true
fi

# Remove a instalacao corrente e reextrai o backup no diretorio pai.
rm -rf "${DESTINO_DIR}"
mkdir -p "$(dirname "${DESTINO_DIR}")"
tar -xzf "${ULTIMO_BACKUP}" -C "$(dirname "${DESTINO_DIR}")"

if systemctl list-unit-files "${SERVICO_PDV}.service" >/dev/null 2>&1; then
  systemctl start "${SERVICO_PDV}" || true
fi

echo "Rollback concluído com sucesso."

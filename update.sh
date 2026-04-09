#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=== AI Dev Agents - Update ==="
echo ""

# Pull latest
echo "Atualizando repositorio..."
cd "$SCRIPT_DIR"
git pull

# Re-instalar (re-cria symlinks)
echo ""
bash "$SCRIPT_DIR/install.sh"

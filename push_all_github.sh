#!/usr/bin/env bash
# Script auxiliar para sincronizar los 2 subproyectos y el repositorio raíz en GitHub.
# Uso:
#   ./push_all_github.sh                           # Sube subproyectos y raíz (si origin ya está configurado)
#   ./push_all_github.sh <URL_REPO_RAIZ_GITHUB>    # Configura origin del repo raíz y sube todo

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== 1/3 Subiendo cambios de geo-3d-viewer (Godot) ==="
git -C "$ROOT_DIR/geo-3d-viewer" push origin master

echo "=== 2/3 Subiendo cambios de geo-3d-viewer-c (C++17) ==="
git -C "$ROOT_DIR/geo-3d-viewer-c" push origin master

echo "=== 3/3 Subiendo repositorio raíz (Suite + Documentos + Resultados) ==="
if [[ $# -ge 1 ]]; then
    if git -C "$ROOT_DIR" remote get-url origin >/dev/null 2>&1; then
        git -C "$ROOT_DIR" remote set-url origin "$1"
    else
        git -C "$ROOT_DIR" remote add origin "$1"
    fi
fi

if ! git -C "$ROOT_DIR" remote get-url origin >/dev/null 2>&1; then
    echo "[AVISO] El repositorio raíz aún no tiene remoto 'origin'."
    echo "Crea un repositorio vacío en GitHub (ej. geo-3d-suite) y ejecuta:"
    echo "  ./push_all_github.sh https://github.com/vbustamanteo/geo-3d-suite.git"
    exit 0
fi

git -C "$ROOT_DIR" push -u origin main
echo "=== Todo sincronizado correctamente en GitHub ==="

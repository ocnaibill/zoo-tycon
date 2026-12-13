#!/usr/bin/env bash
# Exporta o Refúgio do Cerrado para web (HTML5/WebAssembly).
#
# O projeto continua sendo um projeto .NET por causa do plugin do MCP, e o Godot
# não exporta projetos .NET para web. Então este script:
#   1. copia o projeto para uma pasta temporária, sem o plugin do MCP e sem o C#;
#   2. baixa só o template web oficial (~10 MB, não o pacote de 1,2 GB);
#   3. exporta com o Godot padrão (sem .NET) em modo headless.
#
# Variáveis:
#   GODOT         binário do Godot padrão 4.7.x (padrão: godot no PATH)
#   GODOT_VERSAO  versão dos templates (padrão: 4.7.2)
#   SAIDA         pasta de saída (padrão: build/web)
#   TEMPLATE_WEB  web_nothreads_release.zip já baixado (opcional)
set -euo pipefail

RAIZ=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-godot}
GODOT_VERSAO=${GODOT_VERSAO:-4.7.2}
SAIDA=${SAIDA:-$RAIZ/build/web}
TEMPLATE_WEB=${TEMPLATE_WEB:-}

# Os assets ficam no Git LFS: sem "git lfs pull", eles são só ponteiros de texto
# e o export sai sem arte nem som (e sem erro fatal).
if grep -rlsq --include='*.png' --include='*.wav' --include='*.ttf' \
	'^version https://git-lfs' "$RAIZ/assets"; then
	echo "ERRO: assets do Git LFS não baixados. Rode: git lfs install && git lfs pull" >&2
	exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

if [ -z "$TEMPLATE_WEB" ]; then
	python3 -I "$RAIZ/web/baixar_template_web.py" "$GODOT_VERSAO" "$TMP/templates"
	TEMPLATE_WEB="$TMP/templates/$GODOT_VERSAO.stable/web_nothreads_release.zip"
fi

COPIA="$TMP/projeto"
rsync -a \
	--exclude='.git/' --exclude='.godot/' --exclude='.DS_Store' \
	--exclude='addons/godot_mcp/' --exclude='*.csproj' --exclude='*.sln' \
	--exclude='bin/' --exclude='obj/' --exclude='build/' --exclude='export/' \
	--exclude='tools/' --exclude='docs/' --exclude='web/' --exclude='video/' \
	--exclude='.claude/' --exclude='.ai-game-dev/' --exclude='.env' \
	--exclude='scenes/testes/' --exclude='scripts/Testes/' \
	"$RAIZ/" "$COPIA/"
python3 -I "$RAIZ/web/preparar_copia.py" "$COPIA" "$TEMPLATE_WEB"

echo "Importando recursos..."
"$GODOT" --headless --path "$COPIA" --import >"$TMP/import.log" 2>&1 || {
	cat "$TMP/import.log"
	exit 1
}

mkdir -p "$SAIDA"
echo "Exportando para $SAIDA..."
"$GODOT" --headless --path "$COPIA" --export-release "Web" "$SAIDA/index.html"
ls -lh "$SAIDA"

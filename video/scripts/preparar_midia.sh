#!/usr/bin/env bash
# Prepara as mídias do vídeo de apresentação em video/public:
#   1. grava o jogo com o Movie Maker do Godot (cena testes/gravar_apresentacao);
#   2. converte a gravação para MP4 (H.264) e copia as marcas de tempo para src/;
#   3. copia sprites, música e fontes do jogo.
#
# Variáveis: GODOT (padrão: o Godot .NET em /Applications), PULAR_GRAVACAO=1 para
# reaproveitar a gravação já feita (fica em video/.cache/jogo.avi).
set -euo pipefail

VIDEO=$(cd "$(dirname "$0")/.." && pwd)
JOGO=$(cd "$VIDEO/.." && pwd)
PUB="$VIDEO/public"
GODOT=${GODOT:-/Applications/Godot_mono.app/Contents/MacOS/Godot}
CACHE="$VIDEO/.cache"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"; rm -f "$JOGO/override.cfg"' EXIT

mkdir -p "$CACHE" "$PUB/gravacao" "$PUB/arte" "$PUB/audio" "$PUB/fontes"

if [ "${PULAR_GRAVACAO:-0}" != "1" ]; then
	# override.cfg só durante a gravação: janela 1920x1080 e MJPEG de alta qualidade
	cat > "$JOGO/override.cfg" <<-'CFG'
	[display]

	window/size/window_width_override=1920
	window/size/window_height_override=1080

	[editor]

	movie_writer/mjpeg_quality=0.95
	CFG
	"$GODOT" --path "$JOGO" --import >/dev/null 2>&1 || true
	"$GODOT" --path "$JOGO" --write-movie "$CACHE/jogo.avi" --fixed-fps 30 \
		res://scenes/testes/gravar_apresentacao.tscn -- --marcas="$VIDEO/src/marcas.json" \
		2>&1 | grep -E 'marca|ERROR|SCRIPT' | grep -vE 'leaked|still in use' || true
	rm -f "$JOGO/override.cfg"
fi
if [ -f "$CACHE/jogo.avi" ]; then
	# H.264 pelo codificador de hardware do macOS (nem todo ffmpeg tem libx264);
	# keyframe a cada 0,5 s para recortes precisos no Remotion
	ffmpeg -v error -y -i "$CACHE/jogo.avi" -c:v h264_videotoolbox -b:v 16M -pix_fmt yuv420p \
		-g 15 -c:a aac -b:a 192k -movflags +faststart "$PUB/gravacao/jogo.mp4"
	echo "gravação: $PUB/gravacao/jogo.mp4"
fi

cp "$JOGO"/assets/art/animais/*_parado.png "$JOGO"/assets/art/animais/*_andar.png "$PUB/arte/"
cp "$JOGO"/assets/art/arvores/ipe_amarelo.png "$JOGO"/assets/art/arvores/pequi.png \
	"$JOGO"/assets/art/arvores/muda.png "$PUB/arte/"
cp "$JOGO"/assets/fonts/AtkinsonHyperlegible-*.ttf "$PUB/fontes/"
ffmpeg -v error -y -i "$JOGO/assets/audio/musica_noite.wav" -c:a libmp3lame -q:a 2 "$PUB/audio/musica_noite.mp3"
echo "mídias prontas em $PUB"

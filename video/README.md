# Vídeo de apresentação (Remotion)

Vídeo de ~1 min 30 s que apresenta o Refúgio do Cerrado: a ideia, os animais e as
árvores, o que o jogo ensina, o desafio, a Fase 1 jogada do começo à vitória e um
gancho para as Fases 2 e 3. Feito com [Remotion](https://www.remotion.dev) (React),
1920×1080, 30 fps.

## Como gerar

Precisa de Node 20+, ffmpeg, [uv](https://docs.astral.sh/uv/), do Godot .NET 4.7 (para
gravar o jogo) e de um Mac com Apple Silicon (a voz roda localmente com MLX).

```bash
cd video
npm install
# ambiente da voz (uma vez): Kokoro via mlx-audio, e Whisper para conferir
uv venv --python 3.12 .tts
VIRTUAL_ENV=.tts uv pip install mlx-audio soundfile "misaki[en]" phonemizer-fork espeakng-loader mlx-whisper

.tts/bin/python scripts/gerar_narracao.py --conferir   # narração + src/narracao.json
scripts/preparar_midia.sh           # grava o jogo, converte e copia arte/música/fontes
npx remotion studio                 # pré-visualização e ajustes
npx remotion render Apresentacao out/refugio-do-cerrado-apresentacao.mp4
```

`preparar_midia.sh` roda a cena `scenes/testes/gravar_apresentacao.tscn` com o Movie
Maker do Godot: ela joga sozinha (com um cursor desenhado) e grava em
`src/marcas.json` o início e o fim de cada momento. Os recortes do vídeo usam essas
marcas, então uma nova gravação continua alinhada. Para não gravar de novo, use
`PULAR_GRAVACAO=1 scripts/preparar_midia.sh`.

## Onde mexer

| O quê | Onde |
|---|---|
| Texto falado e legendas | `roteiro.json` (`legenda`; um campo `fala` opcional muda só o que é falado) |
| Voz, velocidade e pausa entre frases | `roteiro.json` (`voz`, `velocidade`, `pausa_entre_frases`) |
| Cenas, textos na tela e recortes do jogo | `src/cenas.tsx` |
| Ordem das cenas, transições e música | `src/Apresentacao.tsx` |
| Cores, fonte, legendas e tempos | `src/base.tsx` |

A narração usa o [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) (82M parâmetros,
Apache 2.0) com a voz brasileira `pf_dora`. `--conferir` transcreve cada faixa com o
Whisper para achar palavra trocada. Também foram testados o Voxtral TTS da Mistral
(soou desanimado, e a licença é não comercial) e o Qwen3-TTS (errou palavras);
`scripts/comparar_vozes.py` gera amostras para comparar.

A duração de cada cena acompanha a narração (`src/narracao.json`), mas algumas
animações (cartões, selos, ciclo) estão marcadas em segundos em `src/cenas.tsx`,
alinhadas às palavras da narração atual: se o texto mudar, ajuste esses tempos.
Para usar outro TTS, gere `public/narracao/<id>.wav` para cada segmento e rode
`python3 scripts/gerar_narracao.py --so-medir`.

## Licenças

A arte, a música e as fontes são as do jogo (CC0 e SIL OFL, ver `CREDITS.md` na raiz).
O Remotion é gratuito para pessoas físicas e equipes de até 3 pessoas.

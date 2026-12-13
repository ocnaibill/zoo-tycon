#!/usr/bin/env python3
"""Gera a narração (uma faixa por segmento do roteiro.json) com o Kokoro, um TTS
local e leve (82M parâmetros, Apache 2.0) que roda no Mac com Apple Silicon (MLX).

Uso (no ambiente .tts, ver README):
    .tts/bin/python scripts/gerar_narracao.py             # gera e mede
    .tts/bin/python scripts/gerar_narracao.py --conferir  # também transcreve com Whisper
    python3 scripts/gerar_narracao.py --so-medir          # só mede wavs já existentes

Grava public/narracao/<id>.wav (48 kHz, mono) e src/narracao.json com a duração
de cada segmento, que a composição usa para montar a linha do tempo. Cada frase é
gerada separada e unida com uma pausa curta (o Kokoro pode cortar textos longos).
"""
import json
import os
import re
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "public", "narracao")


def duracao(caminho):
    r = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", caminho],
        capture_output=True, text=True, check=True)
    return round(float(r.stdout.strip()), 3)


def frases(texto):
    return [f.strip() for f in re.findall(r"[^.!?]+[.!?]+|[^.!?]+$", texto) if f.strip()]


def gerar(roteiro):
    import numpy as np
    import soundfile as sf
    from mlx_audio.tts.utils import load_model

    modelo = load_model(roteiro["modelo"])
    pausa = roteiro.get("pausa_entre_frases", 0.3)
    for seg in roteiro["segmentos"]:
        pedacos, taxa = [], 24000
        for frase in frases(seg.get("fala", seg["legenda"])):
            for r in modelo.generate(text=frase, voice=roteiro["voz"], lang_code="p",
                                     speed=roteiro.get("velocidade", 1.0)):
                taxa = r.sample_rate
                pedacos.append(np.array(r.audio, dtype=np.float32).reshape(-1))
            pedacos.append(np.zeros(int(pausa * taxa), dtype=np.float32))
        audio = np.concatenate(pedacos[:-1])  # sem pausa depois da última frase
        with tempfile.TemporaryDirectory() as tmp:
            bruto = os.path.join(tmp, "fala.wav")
            sf.write(bruto, audio, taxa)
            # normaliza o volume e deixa 48 kHz mono
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", bruto,
                            "-af", "loudnorm=I=-16:TP=-1.5:LRA=11", "-ar", "48000", "-ac", "1",
                            os.path.join(SAIDA, seg["id"] + ".wav")], check=True)


def conferir(roteiro):
    """Transcreve cada faixa com o Whisper, para achar palavra trocada ou cortada."""
    import mlx_whisper

    for seg in roteiro["segmentos"]:
        r = mlx_whisper.transcribe(os.path.join(SAIDA, seg["id"] + ".wav"),
                                   path_or_hf_repo="mlx-community/whisper-large-v3-turbo", language="pt")
        print(f"[{seg['id']}] {r['text'].strip()}")


def main():
    with open(os.path.join(RAIZ, "roteiro.json"), encoding="utf-8") as f:
        roteiro = json.load(f)
    os.makedirs(SAIDA, exist_ok=True)
    if "--so-medir" not in sys.argv:
        gerar(roteiro)
    resultado = []
    for seg in roteiro["segmentos"]:
        d = duracao(os.path.join(SAIDA, seg["id"] + ".wav"))
        resultado.append({"id": seg["id"], "legenda": seg["legenda"], "duracao": d})
        print(f"{seg['id']:10s} {d:6.2f}s")
    with open(os.path.join(RAIZ, "src", "narracao.json"), "w", encoding="utf-8") as f:
        json.dump(resultado, f, ensure_ascii=False, indent=2)
    print(f"total {sum(s['duracao'] for s in resultado):.1f}s")
    if "--conferir" in sys.argv:
        conferir(roteiro)


if __name__ == "__main__":
    main()

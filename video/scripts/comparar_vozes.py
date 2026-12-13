#!/usr/bin/env python3
"""Gera a mesma frase de teste com vários modelos de TTS locais (mlx-audio), para
comparar de ouvido antes de trocar a narração.

Uso (no ambiente .tts, ver README): .tts/bin/python scripts/comparar_vozes.py [saida]
"""
import os
import sys
import time

import numpy as np
import soundfile as sf
from mlx_audio.tts.utils import load_model

TEXTO = (
    "Cada espécie tem uma ficha educativa, com informações de fontes como o ICMBio e a Embrapa. "
    "Jogar também é aprender. Os hóspedes são símbolos do Cerrado: o lobo-guará, "
    "o tamanduá-bandeira e o tatu-canastra."
)
# grafia alternativa, caso o modelo leia a sigla errado
TEXTO_SIGLA = TEXTO.replace("ICMBio", "I-C-M-Bio")

NARRADORA = (
    "Voz feminina brasileira, sotaque do Brasil, calorosa e clara, ritmo tranquilo, "
    "tom de narradora de documentário sobre natureza."
)
NARRADOR = (
    "Voz masculina brasileira, sotaque do Brasil, grave e acolhedora, ritmo tranquilo, "
    "tom de narrador de documentário sobre natureza."
)

CANDIDATOS = [
    # (nome do arquivo, modelo, função que gera)
    ("kokoro_pf_dora", "mlx-community/Kokoro-82M-bf16",
     lambda m, t: m.generate(text=t, voice="pf_dora", lang_code="p", speed=1.0)),
    ("kokoro_pm_alex", "mlx-community/Kokoro-82M-bf16",
     lambda m, t: m.generate(text=t, voice="pm_alex", lang_code="p", speed=1.0)),
    ("qwen3_narradora", "mlx-community/Qwen3-TTS-12Hz-1.7B-VoiceDesign-bf16",
     lambda m, t: m.generate_voice_design(text=t, language="Portuguese", instruct=NARRADORA)),
    ("qwen3_narrador", "mlx-community/Qwen3-TTS-12Hz-1.7B-VoiceDesign-bf16",
     lambda m, t: m.generate_voice_design(text=t, language="Portuguese", instruct=NARRADOR)),
    ("voxtral_pt_female", "mlx-community/Voxtral-4B-TTS-2603-mlx-bf16",
     lambda m, t: m.generate(text=t, voice="pt_female")),
    ("voxtral_pt_male", "mlx-community/Voxtral-4B-TTS-2603-mlx-bf16",
     lambda m, t: m.generate(text=t, voice="pt_male")),
]


def main():
    saida = sys.argv[1] if len(sys.argv) > 1 else "amostras_vozes"
    so = set(sys.argv[2].split(",")) if len(sys.argv) > 2 else None
    os.makedirs(saida, exist_ok=True)
    carregado = {}
    for nome, repo, gerar in CANDIDATOS:
        if so and not any(nome.startswith(s) for s in so):
            continue
        if repo not in carregado:
            carregado.clear()  # um modelo por vez na memória
            print(f"carregando {repo}...", flush=True)
            carregado[repo] = load_model(repo)
        modelo = carregado[repo]
        for sufixo, texto in (("", TEXTO), ("_sigla", TEXTO_SIGLA)):
            inicio = time.time()
            pedacos, taxa = [], None
            for r in gerar(modelo, texto):
                pedacos.append(np.array(r.audio, dtype=np.float32).reshape(-1))
                taxa = r.sample_rate
            audio = np.concatenate(pedacos)
            arquivo = os.path.join(saida, f"{nome}{sufixo}.wav")
            sf.write(arquivo, audio, taxa)
            print(f"{arquivo}: {len(audio) / taxa:.1f}s de áudio em {time.time() - inicio:.1f}s", flush=True)


if __name__ == "__main__":
    main()

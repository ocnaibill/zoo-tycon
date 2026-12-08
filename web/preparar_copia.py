#!/usr/bin/env python3
"""Ajusta uma cópia do projeto para exportar para web com o Godot padrão (sem .NET).

- tira o C# das features e a seção [dotnet] do project.godot;
- desliga o plugin do MCP ([editor_plugins]), que é C# e só existe no editor;
- aponta o preset "Web" para o template baixado.

Uso: preparar_copia.py <pasta da cópia> <caminho do web_nothreads_release.zip>
"""
import re
import sys


def sem_secao(texto, secao):
    return re.sub(rf"^\[{re.escape(secao)}\]\n(?:(?!\[).*\n)*", "", texto, flags=re.M)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    copia, template = sys.argv[1], sys.argv[2]

    caminho = f"{copia}/project.godot"
    texto = open(caminho, encoding="utf-8").read()
    texto = texto.replace('"C#", ', "")
    texto = sem_secao(texto, "dotnet")
    texto = sem_secao(texto, "editor_plugins")
    open(caminho, "w", encoding="utf-8").write(texto)

    caminho = f"{copia}/export_presets.cfg"
    texto = open(caminho, encoding="utf-8").read()
    inicio = texto.index('name="Web"')
    trecho = texto[inicio:]
    trecho = trecho.replace('custom_template/debug=""', f'custom_template/debug="{template}"', 1)
    trecho = trecho.replace('custom_template/release=""', f'custom_template/release="{template}"', 1)
    open(caminho, "w", encoding="utf-8").write(texto[:inicio] + trecho)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Baixa só o template web de dentro do pacote oficial de templates do Godot.

O .tpz oficial tem ~1,2 GB com templates de todas as plataformas. Como ele é um
zip, dá para ler o índice (no fim do arquivo) e baixar apenas os bytes dos
arquivos que interessam usando requisições HTTP com Range.

Uso: baixar_template_web.py <versão, ex. 4.7.2> <pasta de destino>
Grava em <destino>/<versão>.stable/: web_nothreads_release.zip e version.txt.
"""
import io
import os
import sys
import urllib.request
import zipfile

ARQUIVOS = ("templates/web_nothreads_release.zip", "templates/version.txt")


class ArquivoRemoto(io.RawIOBase):
    """Arquivo somente leitura e com seek sobre HTTP (Range)."""

    def __init__(self, url):
        self.url = url
        self.pos = 0
        req = urllib.request.Request(url, method="HEAD")
        with urllib.request.urlopen(req) as r:
            self.url = r.geturl()  # segue o redirecionamento do GitHub uma vez só
            self.tamanho = int(r.headers["Content-Length"])

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, deslocamento, origem=io.SEEK_SET):
        base = {io.SEEK_SET: 0, io.SEEK_CUR: self.pos, io.SEEK_END: self.tamanho}[origem]
        self.pos = base + deslocamento
        return self.pos

    def read(self, n=-1):
        if n is None or n < 0:
            n = self.tamanho - self.pos
        if n == 0 or self.pos >= self.tamanho:
            return b""
        fim = min(self.pos + n, self.tamanho) - 1
        req = urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{fim}"})
        with urllib.request.urlopen(req) as r:
            if r.status != 206:
                raise RuntimeError("o servidor não aceitou download parcial (Range)")
            dados = r.read()
        self.pos += len(dados)
        return dados

    def readinto(self, b):
        dados = self.read(len(b))
        b[: len(dados)] = dados
        return len(dados)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    versao, destino = sys.argv[1], sys.argv[2]
    url = (f"https://github.com/godotengine/godot/releases/download/{versao}-stable/"
           f"Godot_v{versao}-stable_export_templates.tpz")
    pasta = f"{destino.rstrip('/')}/{versao}.stable"
    remoto = io.BufferedReader(ArquivoRemoto(url), buffer_size=1 << 20)
    with zipfile.ZipFile(remoto) as z:
        for nome in ARQUIVOS:
            info = z.getinfo(nome)
            print(f"baixando {nome} ({info.file_size / 1048576:.1f} MB)")
            alvo = f"{pasta}/{nome.split('/', 1)[1]}"
            os.makedirs(pasta, exist_ok=True)
            with z.open(info) as origem, open(alvo, "wb") as saida:
                while bloco := origem.read(1 << 20):
                    saida.write(bloco)
    print(f"template web pronto em {pasta}")


if __name__ == "__main__":
    main()

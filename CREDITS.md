# Créditos e licenças

Registro de autoria, origem, licença e atribuição de todo recurso externo ou de terceiros usado no projeto, conforme a regra do repositório: **o crédito entra junto do recurso**.

## Recursos do jogo

| Recurso | Autor | Origem | Licença | Atribuição |
|---|---|---|---|---|
| Pixel art PNG: lobo-guará, tamanduá-bandeira, tatu-canastra, ipê-amarelo, pequi e muda | Equipe do projeto (Bianco da Costa Oliveira, Jhon Wilker e Gabriel Domingos) | fontes em `tools/sprites_fonte/`, recorte/transparência por [`tools/preparar_sprites.ps1`](tools/preparar_sprites.ps1), saída em `assets/art/`; o lobo-guará usa o sprite fornecido pela equipe e os demais foram produzidos para esta entrega | Autoral do projeto; o sprite do lobo-guará foi fornecido pela equipe; nenhum pixel da imagem de referência inicial foi incorporado | © equipe. A licença de distribuição do repositório ainda não foi definida |
| SVG de interface e cenário: fundo do Cerrado, visitante e ícones de alimentação/água/manutenção | Equipe do projeto (Bianco da Costa Oliveira, Jhon Wilker e Gabriel Domingos) | `assets/art/` (autoral, criado para este projeto) | Autoral do projeto; não contém material de terceiros | © equipe |
| Sprites animados do lobo-guará, tamanduá-bandeira e tatu-canastra (`assets/art/animais/`) | Equipe do projeto, a partir de bases de ScratchIO | Gerados por [`tools/sprites/gerar_animais.py`](tools/sprites/gerar_animais.py): o lobo-guará deriva da raposa, o tamanduá do urso (cabeça, faixa e cauda redesenhadas) e o tatu-canastra é desenhado do zero com o ritmo do javali. Bases em `tools/sprites/fontes_cc0/wild_animals/`, de [Animated wild animals — OpenGameArt](https://opengameart.org/content/animated-wild-animals) | Bases **CC0 1.0** (domínio público); obra derivada da equipe | Atribuição não exigida pela CC0; registrada por transparência: "Animated wild animals" por ScratchIO |
| Visitantes animados `ninja_*.png`, emotes (`assets/art/fx/emote_*.png`), poeira, fumaça, folhas e margarida animadas (`assets/art/fx/`) e capim, arbustos, flores e pedras (`assets/art/cenario/`) | pixel-boy (Pixel-Boy e AAA) | [Ninja Adventure — Asset Pack](https://pixel-boy.itch.io/ninja-adventure-asset-pack), recortado e padronizado por `tools/sprites/importar_packs.py` (local) | **CC0 1.0** (domínio público) | Atribuição não exigida pela CC0; registrada por transparência: "Ninja Adventure" por pixel-boy |
| Visitantes animados `cidadao_*.png` (`assets/art/pessoas/`) | Ulerinn | [Citizens 1](https://ulerinn.itch.io/free-citizens-1), recortado por `tools/sprites/importar_packs.py` (local) | **CC0** — uso livre em jogos; a licença do autor **não permite redistribuir ou vender o pack**, por isso só os sprites usados entram no jogo | Atribuição não exigida; registrada por transparência: "Citizens 1" por Ulerinn |
| Árvores em pixel art (`assets/art/arvores/`) | Equipe do projeto | Convertidas da arte original da equipe (`assets/art/ipe_amarelo.png`, `pequi.png`, `muda.png`) por [`tools/sprites/converter_arvores.py`](tools/sprites/converter_arvores.py); o ipê ganha a copa amarela da floração | Autoral do projeto | © equipe |
| Efeitos e cenário em pixel art: moeda, pétala, borboleta e cupinzeiro (`assets/art/fx/`, `assets/art/cenario/`) | Equipe do projeto | Desenhados como mapas de caracteres em [`tools/sprites/gerar_fx.py`](tools/sprites/gerar_fx.py) | Autoral do projeto | © equipe |
| Shader de balanço ao vento (`assets/shaders/balanco_vento.gdshader`) | Equipe do projeto | Escrito para este projeto | Autoral do projeto | © equipe |
| Efeitos sonoros: clique, confirmar, erro, construir, plantar, rodada, vitória, falha | Equipe do projeto | `assets/audio/`, gerados por [`tools/gerar_audio.ps1`](tools/gerar_audio.ps1) | Autoral; síntese digital própria, sem samples de terceiros | © equipe |
| Tema musical: Noite Estrelada | Equipe do projeto | `assets/audio/musica_noite.wav`, gerado por [`tools/gerar_musicas.ps1`](tools/gerar_musicas.ps1) | Autoral; síntese digital própria, sem samples de terceiros | © equipe |
| Fonte Atkinson Hyperlegible — Regular e Bold | Braille Institute of America, Inc. | [Google Fonts — Atkinson Hyperlegible](https://fonts.google.com/specimen/Atkinson+Hyperlegible) | SIL Open Font License 1.1 | O texto completo está em [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt); copyright 2020 Braille Institute of America, Inc. |

**Recursos de terceiros:** só os três packs **CC0** listados acima (Animated wild animals, Ninja Adventure e Citizens 1), todos gratuitos; os originais ficam fora do repositório, em `tools/sprites/fontes_cc0/` (pasta local). Não foram usados packs pagos, bancos de imagens, músicas ou gravações de terceiros. As fichas educativas citam documentos e páginas institucionais apenas como **referência bibliográfica**; elas não são assets e estão listadas em [`docs/fontes-conteudo.md`](docs/fontes-conteudo.md).

## Ferramentas

| Ferramenta | Autor | Origem | Licença | Observação |
|---|---|---|---|---|
| Godot Engine 4.7.2 (.NET) | Juan Linietsky, Ariel Manzur e contribuidores | [godotengine.org](https://godotengine.org/) | MIT | Engine do jogo |
| .NET 8 | Microsoft e contribuidores | [dotnet.microsoft.com](https://dotnet.microsoft.com/) | MIT | Runtime/SDK usado pelo projeto |
| Godot-MCP 0.32.0 | Ivan Murzak | [github.com/IvanMurzak/Godot-MCP](https://github.com/IvanMurzak/Godot-MCP) | MIT, conforme o catálogo do addon | Addon **opcional** de desenvolvimento; não é conteúdo do jogo |

## Verificação

- [x] Toda a arte (PNG e SVG) e todo o áudio (WAV) do jogo são do projeto ou derivam de bases CC0 registradas acima, e estão dentro de `assets/`.
- [x] A pixel art foi produzida para o projeto, com o sprite do lobo-guará fornecido pela equipe; a imagem de referência inicial serviu apenas de guia de estilo e não entrou no jogo.
- [x] A fonte acompanha o texto da licença OFL.
- [x] As referências das fichas estão registradas com URL e data de acesso.
- [x] Áudios, imagens e fonte estão cobertos pelas regras do Git LFS (`.gitattributes`: `*.png`, `*.svg`, `*.wav`, `*.ttf`); confirmar com `git lfs ls-files` depois de adicioná-los ao índice.
- [ ] Definir e registrar a licença de distribuição do código e da arte original do projeto.
- [ ] Revisar os links das fontes antes da entrega final.

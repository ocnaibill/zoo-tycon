# Refúgio do Cerrado

> Título provisório.

Simulação educativa de gestão de um zoológico de acolhimento de animais resgatados do Cerrado, no Distrito Federal. Em três fases curtas, o jogador equilibra receitas e despesas, cuida dos animais e melhora o espaço com vegetação regional.

Projeto da disciplina **Projeto Aplicado VII — Jogos Digitais** (UnDF, 2026.2), da professora Cintia Costa.
Equipe: Bianco da Costa Oliveira, Jhon Wilker e Gabriel Domingos.

- **Engine:** Godot 4.7.2 (versão **.NET / Mono**)
- **Linguagem:** GDScript (o C# fica só no plugin do MCP, que roda no editor)
- **Estilo:** 2D com visão superior (top-down)
- **Plataforma-alvo:** PC (Windows) e navegador (export web)

Os documentos de planejamento (One-Page Concept, GDD do Marco 1 e Plano de Projeto) estão em [`docs/`](docs/).

## Estado atual (24/11/2026)

O jogo tem o **loop completo das três fases**: acolher o lobo-guará, o tamanduá-bandeira e o tatu-canastra, construir até três recintos, plantar ipê-amarelo e pequi, cuidar dos animais e fechar a partida com resumo final. Pixel art para animais e árvores, interface em SVG, o tema musical **Noite Estrelada**, fonte, tema de interface, fichas com fontes e testes automáticos já estão integrados. O que falta é a validação com jogadores externos e o teste das builds em outras máquinas — veja [`docs/roteiro-teste-externo.md`](docs/roteiro-teste-externo.md).

O tema musical pode ser ouvido fora do jogo em [`docs/audicao-musicas.html`](docs/audicao-musicas.html). Ele toca em loop no menu e nas fases; o volume fica em **Áudio → Música** e é salvo.

---

## Passo a passo para começar

### 1. Instalar as ferramentas

| Ferramenta | Versão | Observação |
|---|---|---|
| [Git](https://git-scm.com/downloads) | qualquer recente | |
| [Git LFS](https://git-lfs.com/) | qualquer recente | **Obrigatório**: imagens, áudio e fontes são versionados com LFS |
| [Godot](https://godotengine.org/download) | **4.7.2, versão .NET** | Baixe a build **".NET"**. A versão padrão (só GDScript) **não abre** este projeto |
| [.NET SDK](https://dotnet.microsoft.com/download) | 8 ou superior | O projeto usa `net8.0` |

Um editor de código é opcional, mas ajuda: [Rider](https://www.jetbrains.com/rider/), [VS Code](https://code.visualstudio.com/) com a extensão C# ou Visual Studio.

No Arch/CachyOS: `sudo pacman -S dotnet-sdk git-lfs` e o Godot .NET pelo AUR (`godot-mono-bin`).

### 2. Configurar o Git (uma vez por máquina)

```bash
git lfs install
git config --global user.name "Seu Nome"
git config --global user.email "seu-email@exemplo.com"
```

### 3. Clonar o repositório

```bash
git clone git@github.com:ocnaibill/zoo-tycon.git
cd zoo-tycon
```

Se os arquivos de imagem aparecerem como textos pequenos de poucas linhas (ponteiros do LFS), rode `git lfs pull`.

### 4. Abrir no Godot

1. Abra o Godot (.NET) e, no Project Manager, clique em **Importar** e selecione o arquivo `project.godot` da pasta.
2. Na primeira abertura o Godot importa os recursos e compila o C#. Isso pode levar alguns minutos.
3. Se aparecer erro de compilação ou o plugin não carregar, vá em **Build** (martelo no topo do editor) e compile de novo, ou rode `dotnet build` na pasta do projeto.

Se o Build falhar com `Your Windows doesn't fully support CET`, abra o editor pelo `abrir_godot.bat` (na raiz do projeto). Ele coloca o SDK 8 local (`../dotnet8`) à frente no `PATH`, e o Godot passa a compilar com o .NET 8 em vez do SDK 10 instalado.

Para jogar, aperte **F5**. A cena principal é `scenes/menu_inicial.tscn` (Jogar inicia a partida na fase 1).

### 5. Primeiro teste

Aperte F5, clique em **Jogar** e leia as instruções. Se a fase 1 abrir, o ambiente está funcionando. O loop completo termina com o resumo das três fases.

Testes automáticos (sem abrir janela), a partir da pasta do projeto:

```bash
godot-mono --headless --path . res://scenes/testes/teste_nucleo.tscn          # balanceamento das três fases
godot-mono --headless --path . res://scenes/testes/teste_fase_1.tscn         # fase 1 pela interface
godot-mono --headless --path . res://scenes/testes/teste_jogo_completo.tscn  # partida completa 1 → 2 → 3
```

Os três terminam com `RESULTADO: OK`. Os valores da economia ficam em [`data/parametros_fase_1.tres`](data/parametros_fase_1.tres), [`data/parametros_fase_2.tres`](data/parametros_fase_2.tres) e [`data/parametros_fase_3.tres`](data/parametros_fase_3.tres) (editáveis no Inspetor do Godot); as regras ficam em `scripts/Nucleo/`.

Para gerar capturas de tela (precisa de janela/renderização):

```bash
godot-mono --path . --rendering-driver opengl3 --resolution 1280x720 res://scenes/testes/teste_captura.tscn
```

As imagens vão para `user://capturas`, que no Windows fica em `%APPDATA%\Godot\app_userdata\Refúgio do Cerrado\capturas`.

Para regerar os recursos originais (PowerShell, Windows):

```powershell
powershell -ExecutionPolicy Bypass -File tools/gerar_audio.ps1      # oito efeitos
powershell -ExecutionPolicy Bypass -File tools/gerar_musicas.ps1    # tema Noite Estrelada
powershell -ExecutionPolicy Bypass -File tools/preparar_sprites.ps1 # PNGs com transparência
```

> **.NET 10 nesta máquina:** se `dotnet build` falhar com “Your Windows doesn't fully support CET”, use o SDK 8 local: `../dotnet8/dotnet.exe build`. O mesmo vale para os comandos do Godot, que precisam encontrar esse SDK no `PATH`.

---

## Estrutura do projeto

```
scenes/             cenas (.tscn): menu_inicial, fase_1 (jogo das três fases), modal
scenes/testes/      cenas que rodam os testes automáticos e as capturas
scripts/            controladores de cena e apresentação (FaseJogo, MenuInicial, Modal,
                    PontoRecinto, PontoArvore, FluxoVisitantes, TemaUI, AudioManager, SessaoPartida)
scripts/Nucleo/     regras do jogo, sem dependência de cena (Simulacao, ParametrosFase,
                    Recinto, EspecieAnimal, EspecieArvore)
scripts/Testes/     testes automáticos
data/               Resources (.tres): parâmetros das fases, animais e árvores
assets/art/         pixel art PNG (animais, árvores, muda) e SVGs de interface/cenário
assets/audio/       oito efeitos e o tema Noite Estrelada sintetizados em WAV
assets/fonts/       Atkinson Hyperlegible (SIL OFL) e o texto da licença
tools/              geradores de áudio/música, preparação dos sprites e fontes PNG
                    (PowerShell; os originais ficam em tools/sprites_fonte/)
addons/             plugins do Godot (godot_mcp, opcional)
docs/               documentação técnica e de planejamento
CREDITS.md          autoria, origem e licença de todo recurso externo
```

O arquivo `scenes/fase_1.tscn` mantém o nome histórico, mas é a cena única do jogo e carrega o controlador `FaseJogo`, que serve às três fases.

### Convenções de GDScript

- O jogo é todo em GDScript para poder ser exportado para web (o Godot 4 não exporta projetos C# para web).
- Arquivos com o nome da classe (`FaseJogo.gd` → `class_name FaseJogo`); funções e variáveis em `snake_case`, constantes em `MAIUSCULAS`.
- Use tipos estáticos (`var saldo: int`, `func custo(c: int) -> int`): o editor acusa erros antes de rodar.
- `AudioManager` e `SessaoPartida` são autoloads: acesse direto pelo nome, sem `class_name`.
- Prefira cenas pequenas (uma por recinto, painel ou fase). Cada pessoa trabalhando em cenas diferentes evita conflito de merge nos `.tscn`.

---

## Trabalhando em equipe com Git

- A branch `main` deve estar sempre abrindo e rodando.
- Crie **branches curtas por tarefa**, por exemplo `feat/rodada-economia` ou `fix/saldo-negativo`, e abra um Pull Request. Um cartão do Trello só vai para *Concluído* depois de revisado por outra pessoa.
- Commits pequenos, com mensagem objetiva (`feat:`, `fix:`, `docs:`, `chore:`).
- **Assets externos:** todo recurso baixado (arte, áudio, fonte) precisa ter autor, origem, licença e atribuição registrados em [`CREDITS.md`](CREDITS.md) **antes** do commit. Use só material com licença compatível.
- Confira com `git lfs ls-files` se os binários de arte e áudio estão indo pelo LFS. Se um `.png` novo não aparecer na lista, o `git lfs install` não foi feito na sua máquina.
- Não commite as pastas `.godot/`, `bin/`, `obj/` e `.ai-game-dev/`. Elas já estão no `.gitignore`.

### Exportar o jogo (Windows e macOS)

Os presets `Windows Desktop` e `macOS` já estão em [`export_presets.cfg`](export_presets.cfg). Falta só instalar uma vez os *export templates* da **mesma versão do editor**, na versão **.NET**:

1. No Godot: **Editor → Gerenciar Modelos de Exportação → Baixar e instalar** (4.7.2 .NET). Ou baixe `Godot_v4.7.2-stable_mono_export_templates.tpz` em [godotengine.org/download/archive](https://godotengine.org/download/archive/4.7.2-stable/) e use **Instalar do arquivo**.
2. Exporte pelo editor (**Project → Export**) ou pelo terminal:

```bash
godot-mono --headless --path . --export-release "Windows Desktop"   # build/windows/RefugioDoCerrado.exe + pasta data_...
godot-mono --headless --path . --export-release "macOS"             # build/macos/RefugioDoCerrado.zip
```

- **Windows:** distribua o `.exe` **junto da pasta `data_RefugioDoCerrado_windows_x86_64`** (não separe). Sem assinatura, o SmartScreen avisa "app desconhecido": *Mais informações → Executar assim mesmo*.
- **macOS:** o build é *universal* (roda nativo em Apple Silicon e em Intel) e **não assinado**. No Mac: descompacte, clique com o botão direito no `.app` → *Abrir*, ou rode `xattr -cr "Refúgio do Cerrado.app"` e abra.
- A pasta `build/` está no `.gitignore`: os executáveis **não** vão para o Git. Publique-os em *Releases* do GitHub.

Teste o executável em outro computador antes de cada marco de entrega.

### Exportar para web (navegador)

O editor .NET não exporta para web, mesmo sem C# no jogo. O script [`web/exportar.sh`](web/exportar.sh) copia o projeto para uma pasta temporária sem o plugin do MCP, baixa só o template web oficial (~10 MB) e exporta com o Godot **padrão** 4.7.2:

```bash
GODOT=/caminho/do/godot-padrao web/exportar.sh   # gera build/web/index.html
```

Para publicar num servidor (homelab), a imagem Docker faz tudo sozinha, inclusive baixar o Godot. Os assets ficam no Git LFS, então o clone precisa do `git-lfs`:

```bash
git lfs install && git lfs pull
docker compose -f web/docker-compose.yml up -d --build   # porta 8090
```

O Godot só roda no navegador em **contexto seguro**: HTTPS ou `localhost`. Abrir por `http://<ip-do-servidor>:8090` mostra o erro "Secure Context". Para a internet, coloque HTTPS na frente (Caddy, Traefik, Nginx Proxy Manager ou Cloudflare Tunnel). Para testar na rede local sem HTTPS, use um túnel SSH: `ssh -L 8090:<servidor>:8090 <host>` e abra `http://localhost:8090`. O export é sem threads, então não precisa de cabeçalhos COOP/COEP.

---

## Opcional: Godot-MCP (agente de IA controlando o editor)

O projeto inclui o addon [Godot-MCP](https://github.com/IvanMurzak/Godot-MCP), que permite a um agente de IA (por exemplo o Claude Code) criar nós, editar cenas e scripts e capturar telas do editor. **É totalmente opcional.** Ele roda em modo local: o servidor MCP é um binário baixado na sua máquina, sem conta e sem enviar o projeto para nuvem.

O arquivo [`.mcp.json`](.mcp.json) já está no repositório e aponta para `http://localhost:8080/mcp`. Ele não contém chave nem token.

Para usar:

1. Abra o projeto no Godot (a compilação do C# carrega o addon). O arquivo [`.env`](.env) do projeto já força o modo **Custom** em `http://localhost:8080`, para o addon **não** tentar a nuvem (`ai-game.dev`), que é o padrão dele.
2. No painel do addon (**AI Game Developer**), confira que o modo é **Custom** com a URL `http://localhost:8080` e inicie o servidor local (**Start Server**). Na primeira vez ele baixa o binário do servidor para `.godot/mcp-server/`, que o Git ignora.
3. Abra o agente de IA na pasta do projeto. O Claude Code lê o `.mcp.json` e pede para aprovar o servidor `ai-game-developer`.

Para outros agentes (Cursor, VS Code, etc.), instale o CLI e gere a configuração:

```bash
npm install -g godot-cli
godot-cli setup-mcp --list
godot-cli setup-mcp <agente> . --url http://localhost:8080 --no-pin
```

**Problemas conhecidos:**

- **Linux com IPv6 desativado:** o servidor tenta escutar em `::1` e fecha logo ao iniciar (`SocketException 99: Cannot assign requested address`). Ative o loopback IPv6: `sudo sysctl -w net.ipv6.conf.lo.disable_ipv6=0`. Vale até reiniciar. Windows normalmente não tem esse problema.
- **Aviso `could not resolve 'System.Diagnostics.Process.resources'` no Output:** é inofensivo.

**Cuidados:**

- **Não use** `godot-cli login` nem o modo *Cloud*. Ele grava uma chave pessoal (`agd_pk_…`) na configuração, e essa chave **nunca** pode ir para o repositório.
- O addon inclui a ferramenta `script-execute`, que executa código C# dentro do editor. Use apenas com agentes e servidores de sua confiança.
- Revise o que o agente alterou (`git diff`) antes de commitar.

---

## Escopo (resumo)

1 mapa, 3 fases, 3 animais (lobo-guará, tamanduá-bandeira e tatu-canastra), até 3 recintos em pontos predefinidos, 2 tipos de árvore (ipê-amarelo e pequi), economia por rodadas, cuidados, fichas educativas com fontes, menu, progressão e resumo final. **Esse escopo está implementado no loop jogável atual.** Fora do escopo: 3D, multiplayer, construção livre, mobile e web. Detalhes em [`docs/`](docs/).

> **Nota:** os documentos do Marco 1 citam GDScript. A decisão atual do grupo é usar **C#**, e os documentos serão atualizados.

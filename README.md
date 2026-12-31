# Miatriz (Miatriz)

Puzzle de lógica em português feito em **Godot 4.8**: coloque um gato em cada linha, coluna e região colorida, sem que dois gatos se encostem (nem na diagonal). Cada nível é gerado por código próprio e só é aceito depois que o resolvedor por backtracking confirma **solução única**.

O jogo é local, sem anúncios, sem coleta de dados, sem cadastro. A internet é usada apenas para consultar o update.json (ver se há uma versão mais nova) e para abrir o link do APK quando o jogador escolher. Sem assets de terceiros: gatos, avatares, ícones, sons e música são desenhados/sintetizados no próprio projeto.

**Versão do APK:** 1.2.0 (código de versão 4).

## Como jogar

- **Toque simples** numa casa vazia: marca um **X**.
- **Toque duplo** (janela tolerante de 450 ms) numa casa: coloca um **gato**; também vale um segundo toque em casa vizinha muito próxima, com o gato indo para a casa do segundo toque.
- **Toque longo** (segurar ~450 ms parado): alternativa para colocar um **gato**.
- **Novo toque** numa casa com X, gato ou erro: limpa a marcação.
- **Arraste o dedo** pelo tabuleiro: se começar em casa vazia, pinta X no caminho; se começar em cima de um X, **apaga os X** do caminho. O modo fica fixo na casa inicial e o arrasto nunca apaga/sobrescreve gatos.
- Um gato errado custa **1 coração**. Se os 3 corações acabarem, a partida termina e pode ser reiniciada.
- O tabuleiro mostra coordenadas: **(coluna, linha)**.
- Quando uma linha ou coluna fica com 1 gato correto e X no resto, o jogo toca um som próprio e dispara uma onda luminosa, uma vez por linha/coluna na partida.

### Dica explicada

O botão **Dica** abre uma explicação real, não apenas um destaque. O motor `HintEngine` aplica esta ordem de prioridade:

1. **Eliminação por gato já colocado**: casas da mesma linha, coluna e vizinhança (incluindo diagonais) recebem X.
2. **Região sem gato com uma única casa possível**.
3. **Linha ou coluna sem gato com uma única casa possível**.
4. **Região/linha/coluna já resolvida**: com um gato, o resto recebe X.

A apresentação usa fundo escurecido, contornos pulsantes nas casas, balão em português e os botões **Aplicar automaticamente** / **Fechar sem aplicar**. Se nenhuma regra segura se aplicar, o jogo diz isso honestamente e sugere **Revelar gato**.

### Conta para dica e pergunta para revelar

- **Dica explicada**: antes de abrir, o jogador resolve uma conta aritmética com teclado numérico próprio.
- **Revelar gato**: antes de revelar uma casa correta, o jogador responde uma pergunta de múltipla escolha com 4 alternativas.
- **Errar a conta ou a pergunta custa 1 coração**, igual a um gato errado; a dica/revelação não é aplicada. Depois do erro, uma nova conta/pergunta é apresentada; também é possível voltar ao tabuleiro.
- Acertar não gasta coração. Se as vidas acabarem na pergunta, aparece a mesma tela de fim de jogo, com opção de tentar de novo.

## Banco oficial de perguntas

O banco fica em **`data/banco-perguntas.json`**, separado do código, e é carregado pelo `QuestionBank`.

- **300 perguntas** oficiais.
- **5 unidades temáticas × 60 perguntas**.
- Em cada unidade: **20 fáceis, 20 médias e 20 avançadas**.
- Unidades: `numeros`, `algebra`, `geometria`, `grandezas-medidas`, `probabilidade-estatistica`.
- Cada pergunta tem: `unidade`, `dificuldade`, `pergunta`, `alternativas` (4), `correta` (índice 0–3) e `explicacao`.
- O arquivo conferido tem **101.969 bytes** e SHA-256 `843f833297084a24828aff12b2571643def01c0afda05da32b527ef3426b5e55`.

A explicação oficial é exibida no feedback após responder, de forma curta e positiva. O jogo também evita repetir perguntas recentes e tenta variar a unidade temática.

### Contas aritméticas por faixa

As contas são geradas por `MathChallenge`, sempre com divisão exata:

| Faixa | Adição | Subtração | Multiplicação | Divisão |
|---|---|---|---|---|
| Fácil | parcelas 1–10 | 5–18 menos 1–4, sem negativo | 1–5 × 1–5 | divisor 2–5 e quociente 1–5 |
| Médio | parcelas 10–49 | 20–99 menos 5–19, sem negativo | 11–25 × 2–9 | divisor 3–12 e quociente 3–12 |
| Avançado | parcelas 125–899 | 20–600 menos 100–700; pode dar negativo | 11–29 × 11–29 | divisor 11–25 e quociente 12–35 |

## Nivelamento adaptativo + escalada por uso

Os dois sistemas se combinam; o nivelamento do jogador define **piso e teto**, e a escalada por uso só caminha dentro deles.

### Nivelamento adaptativo

- Janela com os **últimos 8 resultados** de contas/perguntas.
- Acerto rápido (até **10 s**): **+2** pontos.
- Acerto lento: **+1**.
- Erro: **−2**.
- Pontuação ≤ **−3** → nível **Fácil (0)**.
- Pontuação ≥ **+5** → nível **Avançado (2)**.
- Caso contrário → **Médio (1)**.
- O nível e a janela de resultados são salvos no perfil.

### Escalada por uso

Pontos de uso = usos de dica/revelação no save + usos na partida atual:

- Estágio 1: até 2 pontos — puxa uma faixa para baixo.
- Estágio 2: 3–6 — mantém.
- Estágio 3: 7–11 — mantém.
- Estágio 4: 12–17 — puxa uma faixa para cima.
- Estágio 5: 18 ou mais — puxa uma faixa para cima.

### Combinação final

`faixa = clamp(nivel_jogador + deslocamento_de_uso, piso, teto)`

- Jogador **Fácil**: piso 0, teto **1** — mesmo usando muita dica, não recebe Avançado.
- Jogador **Médio**: piso 0, teto 2 — pode ir de Fácil a Avançado conforme o uso.
- Jogador **Avançado**: piso **1**, teto 2 — mesmo no início, não recebe conta/pergunta boba.

A tela da pergunta mostra os selos discretos **“Nível: Fácil/Médio/Avançado”** e **“Pergunta: Fácil/Média/Avançada”**, sem expor erros ou placar negativo.

## Desafio diário

- O botão **Desafio diário** fica na tela inicial e é desbloqueado ao chegar ao **nível 10**; antes disso mostra cadeado e o marco.
- A chave é a data local `AAAA-MM-DD`.
- A seed é derivada da data (`AAAAMMDD × 2654435761`, com mistura e salts determinísticos). A mesma data gera sempre o mesmo tabuleiro 6×6; datas diferentes tendem a tabuleiros diferentes.
- Cada tabuleiro diário passa pelo gerador e pelo solver: só é aceito com solução única.
- Dias concluídos ficam em `daily.completed_dates`, com `last_completed` e `completed_count`.
- Concluir o diário abre uma tela própria de parabéns, com data, pontuação, coordenadas e total de dias completados. O diário não avança o nível normal.

## Perfil, configurações e compartilhar

- **Perfil**: nome editável (até 24 caracteres), 6 avatares próprios (`gato`, `cachorro`, `coelho`, `coruja`, `raposa`, `panda`) e 6 cores de moldura. Tudo salva automaticamente.
- O avatar e o nome aparecem no topo da tela inicial.
- **Configurações** (engrenagem): interruptores de **música**, **sons** e **vibração**.
- A vibração curta ao errar/perder vida usa `Input.vibrate_handheld`; no desktop ela não tem efeito prático.
- **Compartilhar com amigos**: sem plugin nativo no Godot, o caminho limpo adotado é copiar um texto próprio do jogo para a área de transferência e orientar a colar no app de mensagens. O jogo não abre internet.
- **Termos e privacidade**: texto próprio dentro do app, reforçando que não há coleta, internet, anúncios ou cadastro.
- Rodapé das configurações mostra a versão.

### Música e sons próprios

`tools/generate_sounds.py` sintetiza todos os arquivos em `assets/sounds/`: rabisco do X, bolha de limpar, miado/acerto de gato, erro, vitória, clique, linha completa, revelar, acerto/erro de pergunta, perda de vida e um loop musical suave de 10 s. A música tem volume baixo e pode ser desligada independentemente dos efeitos.

## Salvamento

O progresso fica em:

```text
user://gato_logico_save.json
```

No Linux, normalmente:

```text
~/.local/share/godot/app_userdata/Miatriz/gato_logico_save.json
```

A versão atual do save é **5**, com migração de campos antigos. O arquivo é gravado por escrita atômica (`.tmp` + renomeio). Ele guarda:

- nível atual, níveis concluídos, vitórias e pontuação total;
- contadores totais de dicas e revelações;
- nível adaptativo e janela de resultados;
- histórico de IDs de perguntas recentes;
- nome, avatar e moldura;
- configurações de música/sons/vibração;
- datas do desafio diário;
- partida em andamento: tabuleiro, regiões, solução, células, vidas, pontuação, contadores da partida, linhas/colunas concluídas e histórico de desfazer;
- sementres dos níveis concluídos (`level_seeds`), permitindo rejogar o mesmo tabuleiro;
- medalha atual, derivada dos níveis concluídos.

## Níveis e rejogar

- A tela inicial tem um botão **Níveis** que lista os níveis desbloqueados (até o nível atual).
- Níveis concluídos aparecem marcados; o nível atual está destacado.
- Ao tocar em um nível concluído, o jogo abre o **replay** desse nível: o mesmo tabuleiro é regenerado (mesmas regiões e solução), pois o progresso guarda a semente de cada nível concluído.
- O replay não altera o progresso (nível atual, vitórias, medalha) nem as vidas/dicas da partida original; vencer ou perder no replay oferece voltar à seleção ou continuar.
- Níveis concluídos antes desta versão, sem semente salva: ao rejogar, um novo tabuleiro do mesmo tamanho é gerado e a semente passa a ser salva.

## Medalhas e divisões

- A medalha atual é derivada dos níveis concluídos (salva no progresso).
- Escada longa com 8 medalhas, cada uma com divisões I, II e III (24 ranks, espaçados): Bronze I 3, II 6, III 9; Prata I 12, II 18, III 24; Ouro I 30, II 40, III 50; Platina I 60, II 75, III 90; Diamante I 105, II 125, III 145; Elite I 165, II 190, III 215; Campeão I 240, II 275, III 310; Mestre dos Gatos I 350, II 400, III 450.
- Ao subir de divisão ou trocar de medalha, há comemoração com a nova medalha.
- A medalha atual aparece no perfil e na tela inicial.

## Cartão de conquista

- Na tela de perfil (e na comemoração de subida de rank) existe o botão **Compartilhar conquista**.
- O cartão é vertical 9:16 (1080x1920) e é gerado pelo jogo com arte própria: fundo, mascote, medalha/divisão atual, nível, nome do jogador e frase de gabar.
- Como não há plugin de share nativo no Godot 4.8 nesta versão, o jogo salva o PNG em `user://cartao_conquista.png` e mostra o caminho; abra o arquivo para compartilhar no story.

## Atualização

- O jogo consulta, somente ao tocar em **Verificar atualização** (na tela de configurações), o `update.json` publicado em `https://raw.githubusercontent.com/Douglas130/GatoLogico/main/update.json`.
- Se houver versão mais nova: mostra a versão, as novidades e um botão para abrir o link do APK (abre no navegador).
- Se estiver atualizado: "Você já está na versão mais recente".
- Sem internet/erro: mensagem amigável, sem travar.

## Como rodar

Pré-requisito: Godot 4.8.

```bash
godot --path ~/Projetos/GatoLogico
```

Ou abra `project.godot` no editor e pressione **F5**. A janela é retrato (540×960) e se adapta a celular.

### Testes automatizados

```bash
cd ~/Projetos/GatoLogico

# Gera 20 tabuleiros de cada tamanho (5x5 a 8x8) e confere solução única.
godot --headless --path . -s tests/test_generator.gd

# Regras de partida, gestos do modelo, dica, revelação, linhas, save e nivelamento.
godot --headless --path . -s tests/test_game_logic.gd

# Motor de dicas: cada regra no cenário correto.
godot --headless --path . -s tests/test_hint_engine.gd

# Contas, banco oficial de 300 perguntas, faixas e combinação adaptativa.
godot --headless --path . -s tests/test_challenges.gd

# Gestos do BoardView: toque, duplo toque, janela de 280 ms e arrasto.
godot --headless --path . -s tests/test_gestures.gd

# Desafio diário, perfil, configurações, música e persistência.
godot --headless --path . -s tests/test_settings_profile_daily.gd

# Cliques reais na interface, desafios, vida, vitória, reabertura e próximo nível.
# Precisa de display gráfico; no ambiente local pode usar:
DISPLAY=:0 XAUTHORITY=/run/user/1000/xauth_qqiURe \
  godot --path . -s tests/test_ui_input.gd

# Gera os prints em prints/ (também precisa de display).
DISPLAY=:0 XAUTHORITY=/run/user/1000/xauth_qqiURe \
  godot --path . -s tests/screenshot_runner.gd
```

## Prints de conferência

A pasta `prints/` contém capturas reais em 540×960:

- `01_inicio_nova.png` — tela inicial com perfil, padrão de patinhas, botão de nível e desafio diário bloqueado.
- `02_tabuleiro_em_jogo.png` — tabuleiro 5×5 com gatos, X, coordenadas e HUD.
- `03_tela_da_conta.png` — conta aritmética, teclado, vidas e selos de nível.
- `04_dica_explicada.png` — casas pulsantes, explicação e ações.
- `05_pergunta_multipla_escolha.png`, `05b_pergunta_media.png`, `05c_pergunta_avancada.png` — perguntas das três faixas.
- `06_revelar_gato.png` — gato revelado com brilho.
- `07_vitoria.png` — tela de vitória com coordenadas.
- `08_tabuleiro_8x8.png` — tabuleiro grande.
- `09_desafio_diario.png` — desafio diário 6×6.
- `10_conclusao_diaria.png` — tela de conclusão do diário.
- `11_configuracoes.png` — música, sons, vibração, compartilhar, termos e versão.
- `12_perfil.png` — nome, avatar e moldura.
- `folha_contato.jpg` — visão geral das telas.

## Como exportar o APK

O preset Android se chama `Android`, usa arquiteturas `arm64-v8a` e `armeabi-v7a`, não inclui `tests/*` e inclui explicitamente `data/banco-perguntas.json`. O APK não declara permissão de internet.

Exemplo local com JDK 21 e Android SDK próprios:

```bash
cd ~/Projetos/GatoLogico
export JAVA_HOME="$HOME/AndroidBuild/tools/jdk21"
export ANDROID_HOME="$HOME/AndroidBuild/sdk"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/build-tools/36.1.0:$PATH"

~/.local/bin/godot --headless --path . --export-release \
  "Android" build/GatoLogico-teste.apk
```

A keystore e sua senha ficam fora do git. A assinatura é validada com `apksigner`, e o APK é servido apenas na interface Tailscale, sem publicar em loja ou remote.

## Estrutura

- `scripts/puzzle_generator.gd` — gera solução e regiões contíguas preservando solução única.
- `scripts/puzzle_solver.gd` — resolvedor por backtracking e validação.
- `scripts/game_logic.gd` — estado da partida, gestos, vidas, dicas, revelação, linhas completas, undo, save/load.
- `scripts/hint_engine.gd` — regras e textos das dicas explicadas.
- `scripts/math_challenge.gd` — contas por faixa, estágios de uso e combinação adaptativa.
- `scripts/question_bank.gd` — carregamento e validação do banco JSON de 300 perguntas.
- `scripts/daily_challenge.gd` — data, seed determinística e conclusão do desafio diário.
- `scripts/save_manager.gd` — save JSON v5, perfil, configurações, diário, nivelamento, medalhas e sementres de níveis.
- `scripts/level_selection.gd` — lista de níveis desbloqueados e sementre de níveis concluídos (rejogar).
- `scripts/medal_ranks.gd` — escada de medalhas com divisões I, II e III.
- `scripts/conquista_card.gd` — montagem do cartão de conquista (1080x1920).
- `scripts/update_checker.gd` — consulta o update.json publicado no GitHub e compara versões.
- `scripts/board_view.gd` — tabuleiro, gestos, animações, ondas e coordenadas.
- `scripts/hint_glow.gd` — contornos pulsantes da dica.
- `scripts/main.gd` — todas as telas e fluxos.
- `scripts/avatar_art.gd`, `scripts/cat_art.gd`, `scripts/heart_art.gd`, `scripts/gear_art.gd` — arte própria por código.
- `scripts/sound_fx.gd` — efeitos e música.
- `data/banco-perguntas.json` — banco oficial de perguntas.
- `tools/generate_sounds.py` — síntese dos WAVs.
- `tools/gerar_cartao_conquista.gd` — gera o cartão de conquista de exemplo.
- `scenes/main.tscn` — cena principal.
- `tests/` — testes automatizados e gerador de prints.

O progresso e a partida em andamento são salvos automaticamente a cada ação relevante.

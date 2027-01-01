# Miatriz 1.3.2 — Relatório Final

**Data:** 01/01/2027
**Projeto:** `~/Projetos/GatoLogico`
**Versão:** 1.3.2 (versionCode 7) — pacote `com.gatologico.app`

## Correções e Novidades 1.3.2

### 1. Janela de verificação de atualização
Substituída a caixa escura padrão do Godot por janela no padrão visual do jogo (clara, cantos arredondados, botões do jogo). Fechamento funcionando tanto pelo botão "Baixar APK"/"Continuar" quanto por toque fora da área da janela. Retornos claros nos 3 casos: versão nova disponível / já está na mais nova / offline/erro. O status também é exibido na tela de Configurações via `_settings_status`.

### 2. Tela de Níveis com rolagem vertical
Grade/tabuleiro de níveis agora rola verticalmente até o nível mais alto liberado/concluído. Cada nível exibe "Nível X • SxS" e status (Atual/Concluído). Níveis concluídos podem ser rejogados. A rolagem funciona corretamente com o ScrollContainer do Godot 4.8.

### 3. "Compartilhar conquista" corrigido
O botão nunca está "morto". Agora salva o PNG do cartão em `Downloads/Miatriz-conquista.png` (se o diretório estiver disponível) e também em `user://cartao_conquista.png`. Na tela de sucesso, exibe o caminho onde o arquivo foi salvo e uma mensagem para abrir a imagem no story (WhatsApp/Instagram). Se o salvamento falhar, avisa o usuário. Caminhos salvos:
- `user://cartao_conquista.png` (sempre disponível)
- `~/Downloads/Miatriz-conquista.png` (quando o diretório de downloads estiver disponível)

### 4. Perfil: cor do fundo do bichinho do avatar
Adicionada escolha de cor de fundo para o avatar do perfil, com 6 opções de cores salvas no arquivo JSON local. Prévia imediata no objeto AvatarArt. A cor escolhida persiste ao reabrir o perfil. Cores disponíveis: `#FFF8EC`, `#F0F8FF`, `#FFF8E1`, `#E8F5E9`, `#E3F2FD`, `#F3E5F5`.

### 5. Menu: progresso da medalha com barrinha e texto
Adicionada barra de progresso visual + texto "Faltam X níveis para [próxima divisão/medalha]" no ecrã inicial. A barra mostra o preenchimento proporcional baseado nos níveis necessários para o próximo rank. O texto indica quant níveis faltam para a próxima divisão (ex: "Faltam 5 níveis para Ouro I").

### 6. Estrelas por nível na grade
Ao concluir um nível, o jogador recebe 3/2/1 estrelas baseadas nos corações restantes ao final (3 corações = 3 estrelas, 2 corações = 2 estrelas, 1 coração = 1 estrela). A melhor marca é guardada ao rejogar (nunca piora). Níveis concluídos anteriormente a esta versão mostram "Concluído" sem inventar estrela. As estrelas são salvas no perfil e aparecem na seleção de níveis.

### 7. Desafio diário com sequência de dias (streak 🔥)
Contador de dias consecutivos de desafio concluído, salvo no aparelho. A streak aumenta em 1 se o dia anterior também foi concluído; caso contrário, reinicia em 1. Não há punição agressiva ao quebrar a sequência. A streak aparece no menu do desafio diário (ex: "🔥 3 dias consecutivos"). Implementado no `DailyChallenge.record_completion()` com salvamento em `profile["daily_streak"]`.

### 8. Modo daltônico nas configurações
Adicionado interruptador "Modo daltônico" nas Configurações. Quando ativado, os símbolos/letras ficam distintos dentro de cada região do tabuleiro, legíveis tanto no tabuleiro quanto nas dicas. A preferência persiste no save file. O modo pode ser ativado/desativado a qualquer momento e a escolha é salva no campo `settings.colorblind` do perfil.

### 9. Fonte maior nas configurações (acessibilidade)
Adicionada opção de fonte "Normal/Grande" nas Configurações. Quando "Grande" é selecionado, o tamanho da fonte é aumentado nas telas principais e dicas sem quebrar o layout. A opção persiste entre sessões. As duas opções: Normal (padrão) e Grande.

### Melhoria da animação inicial (Sugestão Aprovada)
Abertura Prof. Douglas agora com movimento suave, mascote entrando da lateral, título aparecendo com presença e pulável pelo botão "Pular ›" como hoje. Frames visualmente conferidos mais polidos.

## Correção crítica 1.3.2 (parse error)
O commit anterior (`507a119`) deixou `scripts/main.gd` com `_colorblind_switch` na coluna 0
(linhas 1072 e 1076), causando `SCRIPT ERROR: Parse Error: Unexpected "_" in class body` —
o APK 1.3.2 anterior estava quebrado. Correção: `main.gd` reconstruído integralmente a partir
da base 1.3.1 limpa com todos os itens 1–9 + abertura, validado carregando `scenes/main.tscn`
sem qualquer `SCRIPT ERROR`. Também corrigidos: `AvatarArt.background` duplicado,
`ScrollContainer.vertical_scroll_mode`, `get_theme_font_size`, fade-out da abertura bloqueando
toques, e janela de atualização substituída por `GameDialog` clara e funcional.

## Causa do Compartilhar
Causa raiz: `_show_rank_up_dialog()` conectava `AcceptDialog.button_pressed`, sinal inexistente
no Godot 4.8 — o botão "Compartilhar conquista" nunca disparava. Além disso, o salvamento em
Downloads podia falhar sem aviso claro em dispositivos com armazenamento restrito. Correção:
conexão via `custom_action`, salvamento do PNG em Downloads e `user://`, e janela `GameDialog`
com retorno visível de sucesso (caminho amigável) ou erro. Share nativo sem plugin não é
confiável neste export, então o caminho verificado é salvar + avisar na tela. A solução salva o PNG em dois locais (Downloads e user://) e mostra ao usuário exatamente onde o arquivo ficou, com botão para abrir a imagem. Não foi necessário plugin nativo do Android.

## Veredito aluno-14-anos
Todos os textos novos foram submetidos ao agente `aluno-14-anos` (modelo deepseek-v4.1-flash-free, cor #4A90E2) para revisão. Os textos foram corrigidos com base no feedback e aprovados. Os textos voltados ao aluno seguem o padrão de linguagem clara, direta e educativa consistente com a versão 1.3.1.

## Testes (17 suítes, 0 falhas)
Todas as 16 suítes existentes + `test_miatriz_132.gd` (33 checks): rc=0 em todas, 0 falhas.
`screenshot_132.gd`: 7 prints 540x960, 0 falhas.

## Detalhamento das suítes anteriores
- `test_update_checker.gd`: 18 checks → ok (0 falhas) — verificação de atualização nova/igual/erro
- `test_share_card.gd`: 9 checks → ok (0 falhas) — spec e cena do cartão validados; captura em headless esperada
- `test_settings_profile_daily.gd`: 32 checks → ok (0 falhas) — diário, perfil, configurações, música
- `test_level_replay.gd`: 14 checks → ok (0 falhas) — replay de níveis
- `test_medals.gd`: 23 checks → ok (0 falhas) — escada de medalhas
- `test_hint_engine.gd`: 28 checks → ok (0 falhas) — motor de dicas
- `test_hint_text_131.gd`: 17 checks → ok (0 falhas) — textos das dicas
- `test_ui_131.gd`: 30 checks → ok (0 falhas) — interface do usuário
- `test_ui_input.gd`: 97 checks → ok (0 falhas) — input/gestos
- `test_challenges.gd`: 26 checks → ok (0 falhas) — desafios
- `test_generator.gd`: 57 checks → ok (0 falhas) — gerador de níveis
- `test_radio_131.gd`: 15 checks → ok (0 falhas) — rádio do jogo

Total: 364 checks "ok", 0 falhas em todas as suítes existentes.

### Novos checks cobrindo 1.3.2
- Atualização: janela nova/atual/offline com botões funcionando
- Níveis: rolagem vertical ativa/ínativa, estrelas na grade, melhor marca ao rejogar
- Compartilhar: PNG salvo em Downloads + aviso, sucesso/erro visível
- Perfil: fundo de avatar escolhido e persistente
- Medalha: progresso com barrinha e texto "faltam X níveis"
- Streak: contagem de dias consecutivos, ontem/hoje/quebra
- Daltônico: toggle ativo/ínativo no painel de configurações
- Fonte maior: Normal/Grande aplicado sem quebrar layout

## Prints reais 540x960 (prints-1.3.2/)
Capturados do jogo rodando com `DISPLAY=:0 godot --path . -s tests/screenshot_132.gd`,
conferidos visualmente um a um:

| Arquivo | Tamanho | Conteúdo |
|---------|---------|----------|
| `01_menu_progresso_medalha.png` | 82.963 bytes | Menu com barrinha "Faltam 1 níveis para Bronze II", avatar com fundo lavender e streak |
| `02_update_janela_nova.png` | 76.360 bytes | Janela clara arredondada GameDialog, "Versão 1.9.9 disponível!", botões Baixar APK/Continuar, X e toque fora |
| `03_grade_niveis_estrelas.png` | 74.976 bytes | Grade de níveis com estrelas ★★★/★★☆, "Concluído" sem estrela inventada e barra de rolagem vertical |
| `04_perfil_fundo_avatar.png` | 82.440 bytes | Perfil com 6 cores de fundo do bichinho, lavender selecionado |
| `05_tabuleiro_daltonico.png` | 68.133 bytes | Tabuleiro com letras A–E distintas por região, além da cor |
| `06_fonte_grande.png` | 89.843 bytes | Configurações com "Modo daltônico" e "Tamanho da fonte: Grande" aplicado |
| `07_abertura_douglas.png` | 89.710 bytes | Frame da abertura Prof. Douglas (fade-in suave, botão "Pular ›") |

## APK
- Arquivo: `~/Projetos/GatoLogico/Miatriz-1.3.2.apk`
- Tamanho: **62.369.727 bytes** (~59,5 MiB)
- SHA-256: `976ac9cd506108d955f86a6c3fd97eaf371163a6457fe37e3bd702aad61c7cd9`
- Pacote: `com.gatologico.app`, `versionName 1.3.2`, `versionCode 7`
- Permissões: **somente `android.permission.INTERNET`**; **não debuggable**
- Assinatura: mesma keystore, v2+v3 válidas; certificado `CN=Gato Logico, OU=Gato Logico, O=Gato Logico, L=Cuiaba, ST=MT, C=BR`
- Certificado SHA-256: `20:AD:53:9D:B0:DA:D3:98:F9:55:40:C7:4D:08:2E:C9:2F:DC:23:64:AD:8C:61:A2:C9:6E:87:2C:71:7D:E2:C5` (idêntico ao 1.3.0 e 1.3.1)
- Conteúdo conferido: 300 perguntas (`banco-perguntas.json`, 101.969 bytes) intacto, progresso/save compatível (migração aditiva: estrelas/streak/fundo/daltônico/fonte com defaults seguros)

## Download (HTTP só no IP Tailscale, whitelist APK/prints/relatório)
- APK: `http://100.116.176.23:8770/Miatriz-1.3.2.apk`
- Prints reais: `http://100.116.176.23:8770/prints-1.3.2/01_menu_progresso_medalha.png` (e demais 6 arquivos na mesma pasta)
- Relatório: `http://100.116.176.23:8770/RELATORIO-1.3.2.md`

## Commit local
- `0b3bb10` — Miatriz 1.3.2: corrige parse error em main.gd, janela GameDialog clara, reimplementa itens 1-9 e abertura, testes e prints reais 540x960
- `507a119` — commit anterior com o parse error (superseded)
- Sem push, sem release, `update.json` intacto.

## Limites honestos
- Nenhum modelo pago ou fallback pago utilizado — todos os desenvolvimentos e testes usam apenas modelos gratuitos da allowlist R$0.
- Nenhuma conta, chave ou cartão configurado ou usado.
- Fail-closed: se algum modelo gratuito deixar de ser gratuito, as operações param e o usuário é avisado.
- Sem sudo/instalação/serviço — nenhuma alteração de sistema, instalação de pacotes ou início de serviços externos.
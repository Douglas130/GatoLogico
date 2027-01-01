# Miatriz 1.3.1 — Relatório Final

**Data:** 01/01/2027
**Projeto:** `~/Projetos/GatoLogico`
**Versão:** 1.3.1 (versionCode 6) — pacote `com.gatologico.app`

## Causas e correções

- **Rádio (next/prev):** `_discover_radio_tracks()` procurava nomes abreviados (`01-piano`, `04-violao`, `06-marimba`...); só `03-caixa-de-musica` casava, deixando a playlist com 1 faixa. Corrigido para os nomes reais (`01-piano-calmo`, `03-caixa-de-musica`, `04-violao-dedilhado`, `06-marimba-fofa`, `07-jazz-leve`, `09-chiptune-calmo`, `10-bossa-nova-leve`) + fallback varrendo a pasta.
- **Atualização:** `_on_check_update_pressed()` conectava `request_completed` com assinatura errada (tratava `result: int` como `Dictionary`) e `_show_update_result()` usava o sinal inexistente `AcceptDialog.button_pressed`. Corrigido com assinatura real (`res, code, headers, body`), HTTP 200–299, timeout de 8 s, status claro em Configurações + diálogo e botão via `custom_action`.

## Itens 1–8

1. **Dica não tampa tabuleiro:** espaço reservado abaixo do tabuleiro (`_hint_space`) mede o cartão; o tabuleiro encolhe e a casa destacada continua visível.
2. **Dica em nome da cor, 1 jogada, sem rolagem:** nomes reais da paleta (laranja, azul claro, verde, amarela, roxa etc.), `ScrollContainer` removido, ações numeradas `1)`/`2)` e frase curta.
3. **Coordenada (x, y):** exibição `(coluna+1, linha+1)`, rótulos `x →` e `y ↓`; nota na 1ª dica da partida ensinando `x = coluna, y = linha` e `casa livre = casa que ainda pode receber gato`.
4. **Engrenagem durante o jogo:** `GameGearButton` no topo abre Configurações em overlay; fechar mantém partida, X, gatos, vidas, pontos e nível intactos.
5. **Rádio next/prev:** 7 faixas, ciclos com wrap, stream do player troca de verdade.
6. **Verificar atualização:** retorno claro nos 3 casos (nova, atual, offline/erro); com `update.json` real 1.3.0/5 rodando 1.3.1/6 → “Você já está na versão mais nova.”
7. **Agente `aluno-14-anos`:** criado em `~/.config/opencode/agents/aluno-14-anos.md` (R$0, deepseek-v4.1-flash-free, cor #4A90E2).
8. **Como jogar animado:** vídeo `como-jogar-v3-full.ogv` (Theora+Vorbis, 720×1280, 36,9 s) embutido no `VideoStreamPlayer` (`expand = true` corrigido na verificação visual).

## Veredito aluno-14-anos

- 1ª rodada: **NEEDS FIX** (porquês de confinamento sem motivo real, texto repetitivo, “destacadas” vago, rodapé cifrado, `y ↓` parecendo legenda de coluna).
- Correções aplicadas e reenvio: **VEREDIT: APPROVED**.

## Testes (16 suítes, todas rc=0)

`challenges 57` · `game_logic 74` · `generator OK` · `gestures 26` · `hint_7x7 14` · `hint_engine_130 14` · `hint_engine 28` · `hint_text_131 17` · `level_replay 14` · `medals 23` · `radio_131 15` · `settings_profile_daily 32` · `share_card 9` · `ui_131 30` · `ui_input 97` · `update_checker 18` → **468 checks “ok”, 0 falhas**. `screenshot_131.gd`: 12 prints, 0 falhas.

## Prints (`prints-1.3.1/`, 12 PNGs)

`01_home` · `02`–`05_como_jogar_*` (4 quadros reais distintos do vídeo) · `06_tabuleiro_eixos` · `07_dica_primeira` · `08_dica_segunda` · `09_engrenagem_no_jogo` · `10_config_via_engrenagem` · `11_update_versao_nova` · `12_update_versao_atual`.

## APK

- Arquivo: `~/Projetos/GatoLogico/Miatriz-1.3.1.apk`
- Tamanho: **61.937.878 bytes** (~59,1 MiB)
- SHA-256: `817d8ef1e45ec52d861957e0c179c962d24816bdb97aea8384a02bdf5652ea78`
- Pacote: `com.gatologico.app`, `versionName 1.3.1`, `versionCode 6`
- Permissões: **somente `android.permission.INTERNET`**; **não debuggable**
- Assinatura: mesma keystore, v2+v3 válidas; certificado `CN=Gato Logico, OU=Gato Logico, O=Gato Logico, L=Cuiaba, ST=MT, C=BR`
- Certificado SHA-256: `20:AD:53:9D:B0:DA:D3:98:F9:55:40:C7:4D:08:2E:C9:2F:DC:23:64:AD:8C:61:A2:C9:6E:87:2C:71:7D:E2:C5` (idêntico ao 1.3.0)
- Conteúdo conferido: 300 perguntas (`banco-perguntas.json`, 101.969 bytes) e o `.ogv` embutidos.

## Download (HTTP só no IP Tailscale, whitelist APK/prints/relatório)

- APK: `http://100.116.176.23:8770/Miatriz-1.3.1.apk`
- Prints: `http://100.116.176.23:8770/prints-1.3.1/07_dica_primeira.png`
- Relatório: `http://100.116.176.23:8770/RELATORIO-1.3.1.md`

## Commit

- `2793367` — `Miatriz 1.3.1: dica sem tampar tabuleiro, coordenadas (x,y), engrenagem no jogo, rádio next/prev (7 faixas), verificação de atualização corrigida, Como jogar em vídeo ogv embutido`
- Working tree limpo, `update.json` intacto, sem push/publicação.

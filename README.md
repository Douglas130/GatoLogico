# Gato Lógico

Puzzle de lógica em português feito em **Godot 4.8**: coloque um gato em cada linha, coluna e região colorida, sem que dois gatos se encostem (nem na diagonal). Cada nível é gerado por código próprio e só é aceito depois que o resolvedor por backtracking confirma **solução única**. Sem anúncios, sem coleta de dados, sem cadastro e sem assets de terceiros.

## Como rodar

Pré-requisito: Godot 4.8 instalado.

```bash
godot --path ~/Projetos/GatoLogico
```

Ou abra `project.godot` no editor do Godot e pressione **F5**. A janela é retrato (540x960) e se adapta a celular.

### Testes

```bash
# Gera 20 tabuleiros de cada tamanho (5x5 a 8x8) e confere solução única,
# validade, conectividade e N regiões.
godot --headless --path . -s tests/test_generator.gd

# Regras de jogo, dica, falha, vitória, save/load e rejeição de save corrompido.
godot --headless --path . -s tests/test_game_logic.gd

# Cliques reais na interface (botões e casas), reabertura e próximo nível.
# Precisa de display gráfico.
godot --path . -s tests/test_ui_input.gd

# Gera os prints em prints/ (precisa de display gráfico).
godot --path . -s tests/screenshot_runner.gd
```

## Como exportar

1. No editor do Godot, instale os **templates de exportação do 4.8** em *Editor > Gerenciar modelos de exportação*.
2. Abra *Projeto > Exportar...* e adicione um preset (Android, Web, Linux ou Windows).
3. Para Android, use um identificador próprio (por exemplo `com.gatologico.app`), escolha a orientação retrato e não adicione permissões de internet, anúncios ou analytics. Gere sua própria keystore e guarde a senha fora do repositório.
4. Exporte para a pasta `build/` (ignorada pelo git). Com um preset chamado `Android`, por exemplo:

```bash
godot --headless --path . --export-release "Android" build/gato-logico.apk
```

## Estrutura

- `scripts/puzzle_generator.gd` — gera solução e regiões contíguas preservando solução única.
- `scripts/puzzle_solver.gd` — resolvedor por backtracking e validação de soluções.
- `scripts/game_logic.gd` — estado da partida, corações, modos Gato/X, desfazer e vitória.
- `scripts/hint_engine.gd` — dicas explicadas em português simples.
- `scripts/board_view.gd` — tabuleiro interativo, coordenadas, gatos, X e destaque de dica.
- `scripts/main.gd` — telas inicial, jogo, vitória e falha.
- `scripts/save_manager.gd` — salvamento automático local em `user://gato_logico_save.json`.
- `scripts/cat_art.gd`, `heart_art.gd`, `app_theme.gd` — arte e visual próprios, desenhados por código.
- `scenes/main.tscn` — cena principal.
- `tests/` — testes automatizados.
- `prints/` — capturas reais das telas principais.

O progresso, a partida em andamento e o histórico de desfazer são salvos automaticamente a cada lance.

# FAULT BELOW

- Игра на Godot 4.3 stable с OpenGL Compatibility. Откройте `project.godot` и запустите `main.tscn`.
- `src/main.gd` связывает пользовательский интерфейс, обучение, хаб и экспедицию. `src/profile_store.gd` и `src/checkpoint.gd` отвечают за профиль и контрольную точку. `tests/` содержит доменные и игровые проверки.
- Начните с [NEXT_AGENT](docs/NEXT_AGENT.md). Требования описаны в [GDD](docs/GDD.md), очерёдность и критерии в [Roadmap](docs/ROADMAP.md).
- Импорт проекта: `godot --headless --path . --editor --import`. Команды игровых тестов и сборки находятся в [.github/workflows](.github/workflows).

# Комната пополнения A-04

Запуск из `main.tscn` в Godot 4.3. Выберите «Обучение» в главном меню и пройдите до шага 6/10, сразу после фонаря. Декорации комнаты находятся в `scenes/tutorial/supply_room_art.tscn`. Существующие терминал и дверь получают модели в `dress_tutorial_supply_room` в `src/main.gd`.

`source/supply_kit.blend` содержит пять коллекций с редактируемыми объектами, материалами и упакованными картами износа. `models/` содержит отдельные GLB с текстурами. При повторном экспорте используйте glTF Binary, ось +Y вверх, выбранную коллекцию и применение модификаторов. В `PressureGate.glb` сохраняйте корневые узлы `Frame` и `Leaf` с общим нулём по центру створки. Терминал имеет ноль по центру исходной области взаимодействия, а передняя панель смотрит в +Z.

Ящик и облицовка имеют простые коллизии в сцене Godot. Столкновение створки и луч взаимодействия с терминалом обслуживают исходные тела туториала.

## Терминал пополнения A‑04

Только терминал редактируется в отдельном `source/refill_terminal.blend`. Корпус шкафа — 620 × 560 × 190 мм, видимая часть экрана — 204 × 114 мм. Центр экрана примерно в 1,35 м над полом. Шкаф развёрнут к проходу на 34° на двух парах коротких кронштейнов. Начало координат совпадает с исходным телом терминала. Янтарный индикатор использует эмиссию материала без источника света.

Воспроизводимый экспорт из корня проекта в Blender 4.3:

```sh
blender -b assets/tutorial/supply/source/refill_terminal.blend --python-expr 'import bpy; bpy.ops.export_scene.gltf(filepath=bpy.path.abspath("//../models/RefillTerminal.glb"), export_format="GLB", export_apply=True)'
```

Форма отсылает к листовым корпусам, утопленному стеклу и отдельным клавишам промышленных панелей. Цвет и освещение сверялись по скриншотам игровых интерьеров. [Fanuc System 6MB на станке Shizuoka 1984 года](https://elliotmade.com/2020/12/01/new-to-me-shizuoka-st-n-cnc-mill/) · [Панель Fanuc System 6](https://www.dnc-electronics.co.uk/parts/fanuc-system/panel/a04b-0209-c201/) · [Abiotic Factor, Office Sector](https://www.ionos.com/digitalguide/server/know-how/abiotic-factor-dedicated-server/) · [Half-Life 2, Black Mesa East](https://hl-inside.me/hl2/walkthrough/chapter5/).

# Шлюз главного меню

Редактируемая сцена находится в `source/airlock.blend`. Модели и текстуры созданы для меню. Текстуры упакованы в BLEND и GLB. Шлюз, лоток, светильник и терминал разделены на объекты.

Чтобы пересобрать исходник и экспорт из корня репозитория в Blender 4.3:

```sh
blender --background --factory-startup --python assets/menu/source/build_airlock.py
```

Команда перезаписывает `source/airlock.blend` и `airlock.glb`. После ручных правок в Blender экспортируйте glTF Binary с камерами и применением модификаторов. Сохраните имена `MenuCamera` и `TerminalGlow`. Godot настраивает игровой свет и анимацию в `scenes/menu/airlock_background.tscn`.

Oswald и Roboto поставляются с лицензиями SIL Open Font License в `fonts/`.

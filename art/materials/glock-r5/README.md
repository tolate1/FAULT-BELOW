# FAULT BELOW · Glock R5 / авторские материалы

Карточка: `FB_PROP_GLOCK_R5_STATIC_REVIEW`. Цветовой проход принят. Это исходники текстур, **не готовый для включения в игру меш**.

- `BaseColor.png`: цвет без запечённого света, sRGB.
- `Roughness.png`, `Metallic.png`, `Height.png`: исходные карты в линейном пространстве, 1536 × 1536.
- `silhouette-qa.json`: 43 сравнения с утверждённым R4, включая повторный импорт GLB; ноль отличающихся пикселей.
- `SHA256SUMS`: контрольные суммы четырёх авторских PNG.

Карты сделаны под атлас R5. Здесь нет сторонней геометрии, .blend, GLB, запечённого AO, Normal или ORM. Не подключать эти карты к другому мешу без проверки UV. Источник формы визуальной версии: [CS:GO Workbench Valve](https://www.counter-strike.net/workshop/workshopresources). Право распространять меш в отдельной игре не подтверждено; интеграции в сборку нет.

См. [разбор решений](../../../.agents/skills/fault-below-source-assets/references/glock-r5-texture-decisions.md).

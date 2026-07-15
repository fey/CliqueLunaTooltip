# Clique Luna Tooltip

Аддон для **World of Warcraft 1.12.1 (vanilla)**, который при наведении курсора на юнит-фрейм
[LunaUnitFrames](https://github.com/Nihilexistent/LunaUnitFrames) показывает в отдельной подсказке,
какое заклинание [Clique](https://www.wowinterface.com/downloads/info6304-Clique.html) скастует по
каждой кнопке мыши с учётом зажатого модификатора — и обновляет строки в реальном времени при
зажатии **Shift / Ctrl / Alt** (по мотивам подсказок аддона Puppeteer).

## Что делает

- Наводишь мышь на пати/рейд-фрейм Luna → появляется подсказка со списком `Кнопка → Заклинание`.
- Зажимаешь Shift/Ctrl/Alt → список мгновенно перестраивается под бинды соответствующего
  модификатора, а в заголовке меняется его метка.
- Наборы биндов (дружественный/враждебный) выбираются автоматически по цели, как в самом Clique.

## Как это устроено

Аддон **не редактирует** файлы Clique и Luna. Всё читается из глобалов в рантайме:

- бинды берутся из `Clique.db.char[<набор>]` (кодировка модификаторов Alt=1 / Ctrl=2 / Shift=4);
- юнит-кнопки — из `LunaUF.Units.frameList`, плюс оборачивается фабрика `LunaUF.Units.CreateUnit`,
  чтобы ловить фреймы, создаваемые динамически (рейд-группы);
- собственные OnEnter/OnLeave навешиваются **поверх** штатных обработчиков Luna (родной тултип
  Luna продолжает работать).

Динамическое обновление реализовано через OnUpdate-поллер состояния модификаторов.

## Установка

1. Скопируй папку `CliqueLunaTooltip` в `Interface\AddOns\`.
2. Убедись, что установлены и включены **Clique** и **LunaUnitFrames** (они указаны в
   `## Dependencies` — без них аддон не загрузится).
3. На экране выбора персонажа включи `Clique Luna Tooltip` в списке аддонов.

## Требования

- Клиент WoW 1.12.1 (Interface `11200`).
- [Clique](https://www.wowinterface.com/downloads/info6304-Clique.html)
- [LunaUnitFrames](https://github.com/Nihilexistent/LunaUnitFrames)

## Настройка

По умолчанию подсказка привязывается к правому краю фрейма (`ANCHOR_RIGHT`). Если она перекрывает
штатный тултип Luna, поменяй якорь в функции `ShowTip` в `CliqueLunaTooltip.lua`
(`"ANCHOR_LEFT"`, `"ANCHOR_TOPRIGHT"` и т.п.).

## Лицензия

[MIT](LICENSE)

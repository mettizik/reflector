# Емоції (на базі "How We Feel")

Український трекер емоцій. Ця папка збирає все в одному місці: прототип, фінальний застосунок і контекст попередніх сесій.

## Структура

| Шлях | Вміст |
|---|---|
| `app/` | Flutter-застосунок для Android (код, тести, `docker/` для збірки, `dist/` з готовим APK) |
| `prototype/index.html` | HTML-прототип для швидких UI-правок: відкрити файл у браузері й оновити сторінку, без збірки |
| `prototype/emotions.data.js` | Слова й координати, генеруються з `app/lib/data/emotions.dart` |
| `tools/` | `sync_emotions.py` генерує дані прототипу зі слів застосунку |
| `context/CONTEXT.md` | Стан проєкту, рішення, відкриті питання |
| `context/sessions/` | Сирі журнали (`.jsonl`) і прочитні версії (`.md`) попередніх сесій Claude |
| `context/emotion_app_snapshot_2026-10-31.zip` | Знімок вихідного коду на момент першої збірки |

## Швидкий старт

Прототип: відкрийте `prototype/index.html` у браузері. Після зміни слів у `emotions.dart` виконайте `python tools/sync_emotions.py`.

Веб-прев'ю справжнього Flutter-застосунку (повільніше, збірка ~2 хв): `cd app/docker && docker compose up preview-web`, далі http://localhost:8080.

PWA-збірка для Cloudflare Pages: `cd app/docker && docker compose run --rm build-web`, результат у `app/dist/web`. На Cloudflare Pages її збирає сам Cloudflare після пушу (build command `bash app/docker/cloudflare-build.sh`).

Збірка APK без встановлення Flutter та Android SDK (потрібен Docker):

```
cd app/docker
docker compose run --rm build-apk
```

Результат: `app/dist/emotion_app-release.apk`. Подробиці в `app/README.md`.

## Походження

Копії зроблено 2026-11-22 з: `metizik/emotion_app`, `metizik/emotion_app.zip`, `work/howfeel`
і журналів сесій у `~/.claude/projects`. Оригінали не змінювалися й не видалялися.

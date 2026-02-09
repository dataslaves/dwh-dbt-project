# DWH dbt Project

Краткое описание: dbt-проект для DWH, со сборкой образа с патченым dbt-trino, генерацией dbt docs и отчёта Elementary через docker-compose.

## Требования
- Docker Compose
- Python 3.12+ (если запускаете локально)

## Быстрый старт (docker-compose)
1. Скопируйте `.env.example` в `.env` и заполните при необходимости. В контейнер передаются переменные из `.env`.
2. Соберите образ с патчами:
   ```bash
   docker compose build dbt-docs
   ```
   (образ `dwh-dbt-python:local` соберётся из Dockerfile с патчами dbt-trino и Elementary).
3. Сгенерировать документацию:
   ```bash
   docker compose run --rm dbt-docs
   ```
   - Внутри запустятся: `dbt deps`, `dbt docs generate --target default --profiles-dir /workspace`, затем `python -m http.server 8080 -d target`.
   - Документация доступна на порту `${DBT_DOCS_PORT:-6130}` (см. `docker-compose.yml`).
4. Сформировать отчёт Elementary:
   ```bash
   docker compose run --rm elementary-report
   ```
   - Команда: `edr monitor report -t default --project-dir /workspace --profiles-dir /workspace --file-path /workspace/reports/elementary_report.html`.
   - Готовый отчёт отдаёт сервис `elementary-ui` на `${ELEMENTARY_PORT:-6140}`.

## Профили dbt
- В `docker-compose.yml` переменная `DBT_PROFILES_DIR` указана как `/workspace`. Убедитесь, что `profiles.yml` лежит в корне проекта или смонтируйте нужный каталог.
- Target по умолчанию в командах — `default`. При необходимости смените в командной строке сервисов.

## Патчи
- `docker/patches/dbt_trino_adapters.sql` копируется в образ и заменяет макросы Trino (null-safe persist_docs, не пишет `properties.type` для временных таблиц, чтобы не падать на каталоге без property `type`).
- Плейсхолдер `elementary_overrides/trino_overrides.sql` (можно удалить COPY, если оверрайдов не требуется).

## Полезные команды локально (без Docker)
```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
dbt deps
dbt test --select orders_customer_metrics --no-partial-parse
dbt docs generate --target default --profiles-dir .
edr monitor report -t default --project-dir . --profiles-dir . --file-path reports/elementary_report.html
```

## Сеть и volume-данные
- Используется внешняя сеть `dwh-platform-net` (см. `docker-compose.yml`).
- Volume: `dbt-target`, `dbt-reports`, `dbt-cache` монтируются в контейнеры.

## Примечания
- Если в логах http-сервера docs видите 404 на `/{{ getIcon(...) }}` — это безвредный запрос из статического фронта dbt docs.
- Для Trino/Elementary нужен таргет `default` (или свой) в `profiles.yml`. Экспортируйте необходимые env-переменные (например, креды).

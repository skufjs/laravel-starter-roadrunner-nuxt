# Laravel Boilerplate (Laravel + Nuxt + RoadRunner + PostgreSQL + Redis)

Универсальный boilerplate для проектов, где **Laravel** отвечает как API, а сайт сделан на **Nuxt**. Всё работает в Docker.

## 🚀 Основные возможности

*   **Современный стек:**
    *   **Nuxt 4** — сайт с серверным рендерингом. Другие режимы (Hybrid, SSG, SPA) включаются настройкой.
    *   **Laravel 13** на **PHP 8.5** и **Octane с RoadRunner** — код остаётся в памяти между запросами, поэтому ответы быстрее.
    *   **PostgreSQL 18.7** — основная база данных.
    *   **Redis 8.12** — кеш, сессии и очередь.
*   **Один адрес для браузера:** запросы `/api/**` сайт сам передаёт в Laravel. CORS не нужен.
*   **Вход через Sanctum:** обычные сессии и cookie Laravel, без токенов в браузере.
*   **Очередь и планировщик** — отдельные контейнеры.
*   **Разделение окружений:** **Development** (правки видны сразу, pgAdmin, Xdebug) и **Production** (multi-stage сборка, только рабочие зависимости, запуск не от root).
*   **Миграции отдельным шагом:** в production выполняются один раз перед запуском новой версии.
*   **Загруженные файлы не пропадают** при деплое: они лежат в отдельном томе.

## 🎯 Для каких проектов

| Что делаете | Режим сайта |
|---|---|
| Интернет-магазин, объявления, новости, соцсеть: данные меняются, поисковики нужны | **SSR**, включён сразу |
| Сайт с разделами разного вида: магазин с блогом и админкой, сервис с лендингом и кабинетом | **Hybrid** |
| Сайт с редкими изменениями, а бэкенд нужен для форм и заявок | **SSG** |
| Админка, CRM, личный кабинет | **SPA**, но проще взять `laravel-starter-roadrunner-vue` |
| Laravel без отдельного сайта: Blade, Inertia, Livewire | `laravel-starter-roadrunner` |
| Сайт без своего бэкенда | `nuxt-starter-*`, без Laravel |

Одна заготовка работает во всех четырёх режимах: меняется только `web/nuxt.config.ts`, а Docker, команды и Laravel остаются прежними. Подробная настройка каждого — в [SETUP.md](SETUP.md), раздел «Режимы сайта: SSR, Hybrid, SSG, SPA».

Octane держит приложение в памяти, и к коду есть требования: см. «Особенности Octane» в [SETUP.md](SETUP.md). Не уверены, что он нужен, — берите `laravel-starter-nginx-uds-nuxt`.

## 📂 Структура проекта

*   `api/` — Laravel: код, Dockerfile, настройки PHP, `.env`.
*   `web/` — Nuxt: страницы, Dockerfile.
*   `docker-compose.yml` — разработка.
*   `docker-compose.prod.yml` — production на сервере.
*   `docker-compose.prod.local.yml` — добавка для запуска production на своей машине.
*   `Makefile` — главный пульт управления проектом.

Это не готовое приложение: файлы копируются в новый проект.

## 🛠 Быстрый старт (Development)

1.  Создайте проекты Laravel и Nuxt — шаг 1 в [SETUP.md](SETUP.md).
2.  Скопируйте в папку проекта файлы boilerplate — шаг 2 в [SETUP.md](SETUP.md).
3.  Настройте окружение и запустите:
    ```bash
    cp api/.env.example api/.env
    make setup
    ```

## 💻 Основные команды (Makefile)

*   `make up` / `make down` — запустить и остановить проект.
*   `make up-prod` — запустить production локально.
*   `make artisan CMD="make:model Post -mc"` — выполнить команду artisan.
*   `make migrate` — выполнить миграции.
*   `make composer-require PACKAGE=vendor/package` — установить пакет Laravel.
*   `make npm-web-require PACKAGE=@pinia/nuxt` — установить пакет для сайта.
*   `make test`, `make lint` — тесты и линтер Laravel.
*   `make logs-web`, `make logs-app`, `make logs-queue` — логи.
*   `make shell` — войти в контейнер приложения.
*   `make validate` — проверить, что всё отвечает.
*   `make help` — все команды.

## 🔗 Доступы (Default)

*   **Сайт:** [http://localhost:3000](http://localhost:3000)
*   **Laravel напрямую:** [http://localhost:8050/api/health](http://localhost:8050/api/health)
*   **pgAdmin:** [http://localhost:8080](http://localhost:8080) — `admin@example.com` / `admin`
*   **PostgreSQL:** `localhost:5432` — `postgres` / `password`
*   **Redis:** `localhost:6379` — пароль `password`

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*

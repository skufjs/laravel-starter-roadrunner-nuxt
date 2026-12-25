# Инструкция по работе с Laravel Boilerplate

Boilerplate для быстрого старта проекта на **Laravel + Nuxt + RoadRunner + PostgreSQL 18.7 + Redis 8.12**.

---

## Содержание

1. [Для каких приложений подходит](#для-каких-приложений-подходит)
2. [Структура проекта](#структура-проекта)
3. [Быстрый старт (Development)](#быстрый-старт-development)
4. [Работа с окружениями](#работа-с-окружениями)
5. [Сайт на Nuxt](#сайт-на-nuxt)
6. [Режимы сайта: SSR, Hybrid, SSG, SPA](#режимы-сайта-ssr-hybrid-ssg-spa)
7. [Вход через Sanctum](#вход-через-sanctum)
8. [Очередь и расписание](#очередь-и-расписание)
9. [Особенности Octane](#особенности-octane)
10. [Команды Makefile](#команды-makefile)
11. [Тестирование](#тестирование)
12. [Production-деплой](#production-деплой)
13. [Архитектура Docker](#архитектура-docker)
14. [Конфигурация сервисов](#конфигурация-сервисов)
15. [Отличия от варианта без Nuxt](#отличия-от-варианта-без-nuxt)
16. [Troubleshooting](#troubleshooting)

---

## Для каких приложений подходит

- **Сайты, которые должны находить поисковики:** магазин, новости, объявления, блог.
- **Сайты с личным кабинетом** и другими разделами за логином.
- **Проекты, где у API несколько клиентов:** сайт, мобильное приложение, бот.

Если поисковики не нужны, проще `laravel-starter-roadrunner-vue`.

Если отдельный API не нужен (Blade, Livewire, Inertia), берите `laravel-starter-roadrunner`: там Laravel сам отдаёт страницы.

Сайт только показывает страницы, вся логика и база — в Laravel.

---

## Структура проекта

```text
├── api/                              # Laravel
│   ├── .env.example                  # Готовый .env для разработки
│   ├── .rr.yaml                      # Настройки RoadRunner
│   ├── app/Http/Controllers/HealthController.php  # Проверка базы и Redis
│   ├── bootstrap/app.php             # Настройки приложения: Sanctum, прокси
│   ├── config/octane.php             # Настройки Octane
│   ├── docker/php.Dockerfile         # Образы PHP для разработки и production
│   ├── docker/php/                   # php.ini и php.prod.ini
│   ├── routes/api.php                # Маршруты API
│   └── tests/Feature/HealthTest.php  # Пример теста
├── web/                              # Nuxt, свой package.json
│   ├── docker/node.Dockerfile        # Образы для разработки и production
│   ├── app/pages/index.vue           # Страница: показывает ответ API
│   ├── server/utils/laravel.ts       # Передача запросов в Laravel
│   ├── server/api/, server/routes/   # Какие адреса передаются
│   └── nuxt.config.ts                # Настройки Nuxt и режим сайта
├── docker-compose.yml                # Разработка
├── docker-compose.prod.yml           # Production (сервер, Dokploy)
├── docker-compose.prod.local.yml     # Добавка к prod: открытый порт на своей машине
├── .env.docker                       # Docker-переменные, если api/.env в проекте уже есть
├── .env.production.example           # Пример production-переменных
├── Makefile                          # Все команды
└── README.md / SETUP.md              # Документация
```

`api/` и `web/` независимы: у каждой папки свои зависимости и свой образ.

---

## Быстрый старт (Development)

### Предварительные требования

- **Docker** и **Docker Compose** >= 2.24
- **PHP 8.3+**, **Composer** и **Node.js 24** с **npm** — только чтобы создать проект (шаг 1)
- **Make** и **Git**

### Шаг 1. Создание проектов Laravel и Nuxt

```bash
mkdir my-project
cd my-project
composer create-project laravel/laravel api
cd api
composer config platform.php 8.5.14
php artisan install:api --without-migration-prompt
composer require laravel/octane spiral/roadrunner-http spiral/roadrunner-cli
rm -rf database/database.sqlite package.json vite.config.js .npmrc resources/css resources/js
cd ..
npm create nuxt@latest web -- --template minimal --packageManager npm --no-gitInit --no-modules
git init
```

- `composer config platform.php` — подбирать пакеты под PHP из контейнера, даже если на компьютере другая версия.
- `install:api` ставит Sanctum и файл `routes/api.php`.
- `octane:install` выполнять не нужно: всё, что он создаёт, уже есть в boilerplate и в образе.
- `rm` убирает SQLite и сборку фронтенда из Laravel: база здесь PostgreSQL, а сайт живёт в `web/`.
- `--no-gitInit` — чтобы репозиторий был один, в корне проекта.

### Шаг 2. Копирование файлов boilerplate

Выполните в папке проекта:

```bash
rsync -a --exclude .git --exclude .idea --exclude .DS_Store --exclude /README.md --exclude /SETUP.md \
  ~/WorkSpace/boilerplates/laravel/laravel-starter-roadrunner-nuxt/ ./
```

Команда добавит новые файлы и заменит три файла Laravel: `.env.example`, `bootstrap/app.php` и `routes/api.php`, и два, созданных Nuxt: `nuxt.config.ts` и `app/app.vue`. Копируйте сразу после шага 1, пока своего кода в проекте нет.

### Шаг 3. Настройка .env

```bash
cp api/.env.example api/.env
```

Файл один на всё: его читают и Laravel, и Docker Compose. Значения для разработки уже готовы. Если порт занят другим проектом, поменяйте его в начале файла.

### Шаг 4. Запуск

```bash
make setup
```

Эта команда:
1. соберёт образы и установит зависимости;
2. создаст `APP_KEY`, если его ещё нет;
3. запустит контейнеры и дождётся их готовности;
4. выполнит `storage:link` и миграции.

**Готово!** Проект доступен:
- **Сайт:** http://localhost:3000
- **API через сайт:** http://localhost:3000/api/health
- **Laravel напрямую:** http://localhost:8050/api/health
- **pgAdmin:** http://localhost:8080

В pgAdmin при добавлении сервера укажите host `laravel-postgres-rr-nuxt`, порт `5432`, а логин и пароль — из `api/.env`.

---

## Работа с окружениями

### Development

```bash
make up          # Запустить
make down        # Остановить
make logs        # Логи всех сервисов
```

- Код монтируется с хоста: правка в `api/` видна при следующем запросе, а в `web/` — сразу, без перезагрузки страницы (HMR). Для этого Octane в разработке перезапускает процесс после каждого запроса. Очередь замечает правки сама.
- Правка расписания в `routes/console.php` тоже подхватывается сама: каждую минуту оно читается заново.
- `node_modules` сайта живут в томе Docker, а не в папке проекта. Новый пакет ставьте через `make npm-web-require PACKAGE=...`. После `git pull` с новыми зависимостями выполните `make composer-install` и `make npm-web-install`.
- Чтобы редактор видел типы, выполните на хосте `npm install` в `web/`.
- Порты Laravel, PostgreSQL, Redis и pgAdmin открыты только для вашей машины.
- После правки `api/.env` выполните `make up`.
- **Запускайте через `make`.** Обычному `docker compose` нужен путь к настройкам: `docker compose --env-file api/.env up -d`.

**Xdebug.** Поставьте в `api/.env` `XDEBUG_MODE=debug` и `XDEBUG_START=yes`, затем `make up`. В PhpStorm слушайте порт 9003 и сопоставьте папку `api/` с `/var/www/laravel`.

### Production на своей машине

```bash
cp .env.production.example .env.production
make key         # напечатает ключ: впишите его в APP_KEY
make up-prod
```

- Код собран внутрь образа, пакетов для разработки в нём нет, процесс работает не от root.
- Миграции выполняет отдельный контейнер `laravel-migrate-rr-nuxt` и завершается. Приложение ждёт его.
- Наружу открыт только порт сайта. Laravel доступен лишь через него.
- Данные лежат в отдельных томах, с базой разработки они не смешиваются.
- Порт сайта общий с разработкой, поэтому сначала выполните `make down`.
- Laravel видит только переменные, перечисленные в начале `docker-compose.prod.yml`. Нужна новая — допишите её туда.

---

## Сайт на Nuxt

Браузер знает один адрес — сайта. Запросы к `/api/**`, `/sanctum/**` и `/storage/**` приходят в Nuxt, а он передаёт их в Laravel по внутренней сети Docker:

```text
браузер → http://localhost:3000/api/users → Nuxt → http://laravel-roadrunner-nuxt:8000/api/users
```

- **CORS не нужен,** cookie работают: для браузера всё это один сайт.
- **В `routes/api.php` приставку `/api` не пишите,** её добавляет Laravel: `Route::get('/users', ...)`, а на странице — `/api/users`.
- **Адрес Laravel** задаёт переменная `NUXT_API_URL`. Она читается при запуске, поэтому поменять адрес можно без пересборки образа.
- **`routes/web.php` через сайт не открыть.** Нужен такой адрес, например `/horizon`, — добавьте файл по образцу `web/server/routes/storage/[...path].ts`.
- **Загрузка файлов** — до 20 МБ вместе с остальной формой. Файлы с диска `public` открываются по `/storage/...`.

Данные на странице берите через `useFetch`:

```ts
const { data } = await useFetch('/api/users');
```

При первом открытии запрос делает сервер Nuxt, и данные сразу есть в HTML: их видят поисковики. Дальше запросы делает браузер.

| Обычный Laravel | Здесь |
|---|---|
| Blade, Inertia | страницы в `web/app/pages/`, адрес берётся из имени файла |
| `routes/web.php` | папка `web/app/pages/` |
| контроллер возвращает `view()` | контроллер возвращает данные или API Resource |
| `npm run dev` (Vite) | ничего запускать не нужно: сайт в контейнере `laravel-web-rr-nuxt` |

---

## Режимы сайта: SSR, Hybrid, SSG, SPA

Режим решает, кто и когда создаёт страницу. Он задаётся в `web/nuxt.config.ts`. Laravel, база и команды от него не зависят.

| | SSR | Hybrid | SSG | SPA |
|---|---|---|---|---|
| Кто создаёт страницу | сервер, на каждый запрос | зависит от адреса | сборка | браузер |
| Для чего | магазин, новости, объявления | сайт из разных частей | лендинг, документация | админка, кабинет |
| Поисковики | отлично | отлично, кроме `ssr: false` | отлично | плохо |
| Свои данные у каждого | да | да, без кеша | только в браузере | да |
| Как обновить содержимое | само | само, по сроку кеша | пересобрать сайт | само |
| Что менять | ничего | `routeRules` | `prerender` | `ssr: false` |

Не уверены — оставьте SSR и добавляйте `routeRules` по мере надобности: это и есть Hybrid.

**Node в production нужен в любом режиме:** через него запросы `/api/**` идут в Laravel. Поэтому Docker и команды одинаковы.

После правки `web/nuxt.config.ts` в разработке Nuxt перезапустится сам, а в production выполните `make up-prod`.

### SSR — включён сразу

Настраивать ничего не нужно. Правила для страниц:

```ts
const { data: product, error } = await useFetch(`/api/products/${id}`);
if (error.value) {
  throw createError({ statusCode: error.value.statusCode ?? 500, fatal: true });
}
```

- **Загружайте данные через `useFetch`, а не `$fetch`.** С `$fetch` запрос уйдёт дважды: с сервера и из браузера. `$fetch` нужен для действий: кнопка, отправка формы.
- **`createError` передаёт код ответа.** Без него страница несуществующего товара ответит 200, и поисковик её запомнит.
- **Cookie посетителя доходят до Laravel** и при загрузке на сервере: `useFetch('/api/...')` передаёт их сам. Вошедший пользователь сразу видит свою страницу.
- **`window` и `localStorage`** на сервере нет: обращайтесь к ним в `onMounted` или внутри `<ClientOnly>`.
- **Общее состояние — только через `useState`.** Переменная `ref` на уровне файла станет общей для всех посетителей, и один увидит данные другого.

### Hybrid — свой способ для каждого адреса

Добавьте в `web/nuxt.config.ts`:

```ts
export default defineNuxtConfig({
  routeRules: {
    '/about': { prerender: true },
    '/blog/**': { swr: 3600 },
    '/admin/**': { ssr: false },
    // остальные адреса — SSR
  },
});
```

| Страница | Правило | Как работает |
|---|---|---|
| «О нас», условия, лендинг без данных из API | `prerender: true` | Создаётся один раз, при сборке |
| Блог, каталог, карточка товара | `swr: 3600` | Создаёт сервер и хранит час. Потом отдаёт старую и в фоне готовит новую |
| Корзина, профиль, поиск | ничего | SSR: создаётся на каждый запрос |
| Админка, личный кабинет | `ssr: false` | Рисует браузер, поисковики не видят |

Правила для `swr`:
- **Только для страниц, одинаковых у всех.** Сервер создаёт такую страницу без cookie, и вошедший пользователь выглядит гостем. Имя и корзину загружайте в браузере: `useFetch('/api/me', { server: false })` внутри `<ClientOnly>`.
- **Не ставьте `swr` на `/api/**`:** ответы Laravel тоже начнут храниться.
- **Параметры в адресе важны:** `/blog?page=1` и `/blog?page=2` хранятся отдельно.
- **Кеш лежит в памяти** и пропадает при перезапуске. Если копий сайта несколько, у каждой он свой.
- **`isr` из примеров в интернете не подходит:** он кеширует только на Vercel и Netlify, а здесь молча ничего не делает.

Правила складываются, а при споре побеждает более точное. `/blog/**` — это и сам `/blog`, и всё внутри него.

### SSG — страницы создаются при сборке

```ts
export default defineNuxtConfig({
  prerender: {
    crawlLinks: true,
    routes: ['/blog/hidden'], // адреса, которые Nuxt не найдёт сам
    ignore: ['/profile', '/admin'], // эти страницы останутся SSR
  },
});
```

С `crawlLinks` Nuxt создаёт все страницы без параметров (`about.vue`) и те страницы с параметром (`blog/[slug].vue`), на которые есть ссылки `<NuxtLink>`. Личные страницы обязательно перечислите в `ignore`: иначе для всех сохранится одна и та же, без данных.

**Во время сборки Laravel недоступен,** поэтому страница с `useFetch('/api/...')` создастся без данных. Решайте для каждой страницы:

- **данных из API нет** — `prerender` подходит;
- **данные есть, но меняются редко** — вместо `prerender` поставьте `swr: 86400`. Первый посетитель получит страницу от сервера, остальные — готовую, и сайт обновится сам раз в сутки. Чтобы обновить сразу, перезапустите контейнер сайта;
- **данные у каждого свои** — загружайте в браузере: `useFetch('/api/...', { server: false })`.

Пример `web/app/pages/index.vue` как раз берёт данные из API: замените его своей страницей или добавьте правило `routeRules: { '/': { prerender: false } }`. В `ignore` её не пишите: он сравнивает начало адреса, и `'/'` исключит весь сайт.

Проверка `error` с `createError`, как в разделе про SSR, здесь особенно важна: с ней сборка остановится, а без неё на сайт молча попадёт пустая страница.

Формы и заявки работают: запросы `/api/**` Nuxt по-прежнему передаёт в Laravel.

### SPA — всё рисует браузер

```ts
export default defineNuxtConfig({
  ssr: false,
});
```

- Запросы делает браузер. `await` перед `useFetch` не нужен: пока `status` равен `pending`, покажите загрузку.
- Адреса те же, `/api/...`: CORS настраивать не надо, cookie работают.
- До запуска Nuxt страница пуста. Своё содержимое для этого момента положите в `web/app/spa-loading-template.html`.
- Вход проверяйте в `web/app/middleware/auth.global.ts`, а права — обязательно в Laravel: middleware в браузере можно обойти.

Если весь проект — SPA, проще `laravel-starter-roadrunner-vue`: там в production вместо Node работает Nginx.

### Как проверить режим

Выполните `make up-prod` и посмотрите исходный HTML:

```bash
curl -s http://localhost:3000/blog
```

- Текст страницы есть — её создал сервер или сборка. Текста нет — `ssr: false`.
- Для `swr` в ответе (`curl -I`) есть заголовок `cache-control: s-maxage=3600`.

`prerender` работает только в собранном сайте, в `make up` его не видно.

---

## Вход через Sanctum

Вход работает на обычных сессиях Laravel: cookie с сессией недоступна для JavaScript, поэтому токены в браузере хранить не нужно. В boilerplate это уже настроено в `api/bootstrap/app.php`, остаётся добавить маршруты в `api/routes/api.php`:

```php
use Illuminate\Support\Facades\Auth;
use Illuminate\Validation\ValidationException;

Route::post('/login', function (Request $request) {
    $credentials = $request->validate([
        'email' => ['required', 'email'],
        'password' => ['required'],
    ]);

    if (! Auth::attempt($credentials)) {
        throw ValidationException::withMessages(['email' => 'Неверная почта или пароль']);
    }

    $request->session()->regenerate();

    return $request->user();
})->middleware('throttle:5,1');

Route::post('/logout', function (Request $request) {
    Auth::guard('web')->logout();
    $request->session()->invalidate();
    $request->session()->regenerateToken();

    return response()->noContent();
})->middleware('auth:sanctum');
```

На сайте:

```ts
await $fetch('/api/login', { method: 'POST', body: { email, password } });
```

- **Кто вошёл,** отвечает `GET /api/user`: данные пользователя или код 401. Свои маршруты закрывайте тем же `->middleware('auth:sanctum')`.
- **CSRF-токен отправлять не нужно:** Laravel 13 видит по заголовку браузера, что запрос пришёл со своего сайта. Браузер шлёт этот заголовок только на `localhost` и по HTTPS, поэтому по адресу вида `http://192.168.0.5:3000` вход ответит 419.
- **`APP_URL` должен совпадать с адресом сайта:** по нему Sanctum узнаёт свой сайт. При другом адресе вошедший пользователь выглядит гостем.
- **Страница, созданная сервером, видит вошедшего:** Nuxt передаёт его cookie в Laravel.
- **Мобильному приложению** нужны токены: добавьте в модель `User` трейт `HasApiTokens` и передавайте токен в заголовке `Authorization: Bearer ...`.

---

## Очередь и расписание

Очередь (`laravel-queue-rr-nuxt`) и планировщик (`laravel-scheduler-rr-nuxt`) — отдельные контейнеры с тем же образом, что и приложение. Запускать `queue:work` и `schedule:work` руками не нужно.

- **В production после ошибки** задача повторяется до трёх раз, на одну попытку даётся 50 секунд. Нужно больше — поднимите в `docker-compose.prod.yml` `--timeout` и `stop_grace_period` очереди и `retry_after` в `config/queue.php`. Порядок такой: `--timeout` меньше `retry_after`.
- **Не хватает одной очереди** — запустите несколько копий в Dokploy или через `docker compose up --scale`. Планировщик держите в одной копии.

---

## Особенности Octane

Обычно PHP запускает приложение заново на каждый запрос. Octane запускает его один раз и держит в памяти.

- **Данные одного запроса могут попасть в другой.** Не храните пользователя, корзину или `Request` в `static`-свойствах и в `singleton`. Вместо `singleton` берите `scoped`: он живёт один запрос.
- **Утечки памяти копятся.** Поэтому в production процесс перезапускается после 500 запросов: `OCTANE_MAX_REQUESTS` в `.env.production`.
- **Число процессов** — `OCTANE_WORKERS`, по умолчанию 4. Столько запросов выполняется одновременно.
- **В разработке таких ошибок не видно:** процесс перезапускается после каждого запроса. Проверяйте важное через `make up-prod`.
- **Настройки сервера** — в `api/.rr.yaml`.

---

## Команды Makefile

`make` или `make help` покажет весь список.

### Управление контейнерами

| Команда | Описание |
|---|---|
| `make setup` | Полная инициализация проекта с нуля |
| `make key` | Напечатать новый APP_KEY для .env.production |
| `make up` | Запустить контейнеры (Dev) |
| `make up-prod` | Собрать и запустить контейнеры (Prod) |
| `make down` | Остановить контейнеры |
| `make down-prod` | Остановить контейнеры (Prod) |
| `make restart` | Перезапустить контейнеры |
| `make build` | Собрать образы (Dev) |
| `make build-prod` | Собрать образы (Prod) |
| `make rebuild` | Пересобрать образы без кэша (Dev) |
| `make rebuild-prod` | Пересобрать prod образы без кэша |
| `make status` | Статус контейнеров |
| `make status-prod` | Статус контейнеров (Prod) |
| `make clean` | Удалить контейнеры и тома |
| `make clean-all` | Полная очистка (контейнеры, образы, тома) |
| `make clean-prod` | Удалить prod контейнеры и тома |
| `make clean-all-prod` | Полная очистка prod (контейнеры, образы, тома) |
| `make dev-reset` | Сброс среды разработки |
| `make prod-reset` | Сброс prod среды |

### Логи

| Команда | Описание |
|---|---|
| `make logs` | Показать логи всех сервисов |
| `make logs-prod` | Показать логи всех сервисов (Prod) |
| `make logs-web` | Просмотр логов сайта (Nuxt) |
| `make logs-web-prod` | Просмотр логов сайта (Prod) |
| `make logs-app` | Просмотр логов приложения |
| `make logs-app-prod` | Просмотр логов приложения (Prod) |
| `make logs-queue` | Просмотр логов очереди |
| `make logs-queue-prod` | Просмотр логов очереди (Prod) |
| `make logs-scheduler` | Просмотр логов планировщика |
| `make logs-scheduler-prod` | Просмотр логов планировщика (Prod) |
| `make logs-migrate-prod` | Просмотр логов миграций (Prod) |
| `make logs-postgres` | Просмотр логов PostgreSQL |
| `make logs-postgres-prod` | Просмотр логов PostgreSQL (Prod) |
| `make logs-redis` | Просмотр логов Redis |
| `make logs-redis-prod` | Просмотр логов Redis (Prod) |
| `make logs-pgadmin` | Просмотр логов pgAdmin |

### Shell-доступ

| Команда | Описание |
|---|---|
| `make shell-web` | Войти в контейнер сайта (Nuxt) |
| `make shell-web-prod` | Войти в контейнер сайта (Prod) |
| `make shell` | Войти в контейнер приложения |
| `make shell-prod` | Войти в контейнер приложения (Prod) |
| `make shell-queue` | Войти в контейнер очереди |
| `make shell-queue-prod` | Войти в контейнер очереди (Prod) |
| `make shell-scheduler` | Войти в контейнер планировщика |
| `make shell-scheduler-prod` | Войти в контейнер планировщика (Prod) |
| `make shell-postgres` | Подключиться к PostgreSQL CLI |
| `make shell-postgres-prod` | Подключиться к PostgreSQL CLI (Prod) |
| `make shell-redis` | Подключиться к Redis CLI |
| `make shell-redis-prod` | Подключиться к Redis CLI (Prod) |

### Laravel, сайт и миграции

| Команда | Описание |
|---|---|
| `make composer-install` | Установить зависимости через Composer |
| `make composer-update` | Обновить зависимости через Composer |
| `make composer-require` | Установить пакет в api (make composer-require PACKAGE=vendor/package) |
| `make composer` | Запустить команду composer (make composer CMD="outdated") |
| `make artisan` | Запустить команду artisan (make artisan CMD="make:model Post -mc") |
| `make tinker` | Запустить Laravel Tinker |
| `make octane-reload` | Перезапустить процессы Octane |
| `make npm-web-install` | Установить NPM зависимости в web |
| `make npm-web-require` | Установить пакет в web (make npm-web-require PACKAGE=@pinia/nuxt) |
| `make npm-web` | Запустить команду npm в web (make npm-web CMD="outdated") |
| `make migrate` | Запустить миграции |
| `make migrate-status` | Показать, какие миграции выполнены |
| `make rollback` | Откатить миграции |
| `make fresh` | Пересоздать базу и запустить сиды |
| `make test` | Запустить тесты Laravel (PHPUnit) |
| `make test-coverage` | Запустить тесты с покрытием кода |
| `make lint` | Проверить и исправить стиль кода Laravel (Pint) |
| `make permissions` | Исправить права на storage и bootstrap/cache |
| `make info` | Показать информацию о проекте |
| `make validate` | Проверить доступность сервисов по HTTP |

---

## Тестирование

```bash
make test           # тесты Laravel, папка api/tests/
make test-coverage
make lint           # стиль кода Laravel (Pint)
```

Тесты Laravel работают с SQLite в памяти (`api/phpunit.xml`), базу разработки они не трогают.

---

## Production-деплой

Перед деплоем проверьте:
- `APP_KEY` создан для этого сервера и сохранён в надёжном месте: без него не расшифровать данные;
- `APP_URL` — настоящий адрес сайта с `https://`;
- `DB_PASSWORD` и `REDIS_PASSWORD` длинные и случайные. Пустые compose не примет;
- `MAIL_*` заполнены, если проект отправляет письма. Значение `log` письма не отправляет;
- настроены резервные копии томов `postgres-data-prod` и `storage-app-prod` (загруженные файлы).

### Dokploy

1. Создайте сервис типа **Compose** и укажите файл `docker-compose.prod.yml`.
2. Перенесите значения из `.env.production` в **Environment**. `WEB_PORT` не нужен: порты наружу не открываются.
3. В **Domains** выберите сервис `laravel-web-rr-nuxt` и порт `3000`. Laravel отдельный домен не нужен: запросы к нему идут через сайт, на `/api/...`. HTTPS и домен берёт на себя Traefik.
4. Если на сервере несколько проектов из этого boilerplate, включите **Isolated Deployments**: имена сервисов у них одинаковые.

Миграции запускаются при каждом деплое сами.

**Если миграция упала,** новая версия не запустится, а старая к этому моменту уже остановлена: сайт не работает до исправления. Посмотрите `make logs-migrate-prod` или логи в Dokploy, исправьте миграцию или верните прошлую версию кода и повторите деплой. Рискованную миграцию сначала проверяйте через `make up-prod`.

---

## Архитектура Docker

```text
                 ┌─────────────┐
                 │   Client    │
                 └──────┬──────┘
                        │ :3000
                 ┌──────▼──────┐
                 │  web, Nuxt  │
                 └──────┬──────┘
                        │ /api/**, /sanctum/**, /storage/**
                 ┌──────▼──────┐  кладёт задачи   ┌────────────┐
                 │   Laravel   │─────────────────►│ Redis 8.12 │
                 │  RoadRunner │                  └─────┬──────┘
                 └──────┬──────┘                        │ забирает
                        │                               │ задачи
                 ┌──────▼──────────┐              ┌─────▼──────┐
                 │ PostgreSQL 18.7 │◄─────────────│  очередь   │
                 └──────▲──────────┘              └────────────┘
                        │
              ┌─────────┴─────────┐
       ┌──────┴──────┐     ┌──────┴──────┐
       │   migrate   │     │ планировщик │
       └─────────────┘     └─────────────┘
      один раз перед
      запуском (prod)
```

В разработке Laravel открыт ещё и напрямую, на порту 8050.

---

## Конфигурация сервисов

- **Сайт** (`laravel-web-rr-nuxt`). Готовность проверяется по `/health`. API эта проверка не касается: если он недоступен, сайт работает и показывает ошибку.
- **Приложение** (`laravel-roadrunner-nuxt`). Octane с RoadRunner: сам отвечает по HTTP, отдельный веб-сервер для PHP не нужен.
- **Очередь и планировщик** (`laravel-queue-rr-nuxt`, `laravel-scheduler-rr-nuxt`). Если процесс упадёт, Docker перезапустит контейнер.
- **Миграции** (`laravel-migrate-rr-nuxt`). Только production. Статус `Exited (0)` для него нормальный.
- **PostgreSQL.** Данные в томе `postgres-data`, в production — `postgres-data-prod`.
- **Redis.** Кеш, сессии и очередь. Сохраняет данные на диск.
- **pgAdmin.** Только разработка.

При запуске в production приложение выполняет `php artisan optimize`: запоминает настройки и маршруты, и запросы обрабатываются быстрее. Поэтому `env()` вызывайте только в файлах `config/`, а в остальном коде берите `config()`.

**Адреса для проверки:** `/up` — Laravel запущен, `/api/health` — отвечают ещё и база с Redis.

---

## Отличия от варианта без Nuxt

| Что | `laravel-starter-roadrunner` | Здесь |
|---|---|---|
| Код Laravel | в корне | в `api/` |
| Сайт | страницы Laravel (Blade, Inertia, Livewire) | `web/`, сервис `laravel-web-rr-nuxt` |
| Настройки | `.env` | `api/.env` |
| Порты в разработке | сайт 8050 | сайт 3000, Laravel 8050 |
| Порт в production | Laravel | только сайт |
| Миграции в production | при запуске приложения | отдельный контейнер |
| Загруженные файлы в production | внутри контейнера | в отдельном томе |
| Команды сайта | `npm-install`, `npm-dev`, `npm-build` | `npm-web-install`, `npm-web-require`, `npm-web`, `logs-web`, `shell-web` |

---

## Troubleshooting

### Сайт не открывается
- `make status`, затем `make logs-web`.
- `port is already allocated` — порт занят. Поменяйте его в `api/.env`.

### Страница пишет «API не отвечает», или `/api/...` отдаёт 502
- `make logs-app`.
- Подробности ошибки Laravel — в `api/storage/logs/laravel.log`.

### Вход отвечает 419
Откройте сайт через `localhost` или HTTPS: см. раздел «Вход через Sanctum».

### Вошёл, а `/api/user` отвечает 401
`APP_URL` не совпадает с адресом сайта в браузере.

### `password authentication failed`
PostgreSQL запоминает пароль при первом запуске. Если поменяли `DB_PASSWORD` позже, верните прежний или удалите данные: `make clean`, затем `make setup`.

### `NOAUTH Authentication required`
Пароль Redis в `api/.env` поменялся, а контейнер остался старый: `make up`.

### Задачи не выполняются
`make logs-queue`. В production очередь помнит старый код до перезапуска, при деплое она перезапускается сама.

### `relation "..." does not exist`
Миграции не выполнены: `make migrate`.

### Нет прав на запись в `storage`
`make permissions`.

### Правка кода не видна
В разработке такого быть не должно. Перезапустите процессы: `make octane-reload`.

### Загрузка файла отдаёт 413
Запрос больше 20 МБ. Поднимите предел в `php.ini` и `php.prod.ini` (`upload_max_filesize`, `post_max_size`) и в `api/.rr.yaml` (`max_request_size`).

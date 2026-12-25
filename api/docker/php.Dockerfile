# ==============================================================================
# Многоэтапный образ PHP + RoadRunner, PHP 8.5 Alpine (Laravel API)
# ==============================================================================
# Context: папка api/
# Stages:
#   php-base     — общая база: PHP, расширения, Composer
#   development  — dev-среда: Xdebug, код монтируется с хоста
#   production   — prod-образ: код и рабочие зависимости внутри
# ==============================================================================

FROM php:8.5.14-cli-alpine3.25 AS php-base

# PIE — установщик расширений PHP
COPY --from=ghcr.io/php/pie:1.6.4-bin /pie /usr/bin/pie

# Расширения PHP. Пакеты для сборки удаляем в том же слое, чтобы образ был меньше
RUN set -eux; \
    apk add --no-cache \
      curl git unzip \
      icu-libs libzip libpng libjpeg-turbo freetype postgresql-libs; \
    apk add --no-cache --virtual .build-deps \
      $PHPIZE_DEPS linux-headers \
      icu-dev libzip-dev libpng-dev libjpeg-turbo-dev freetype-dev postgresql-dev; \
    docker-php-ext-configure gd --with-freetype --with-jpeg; \
    docker-php-ext-install -j"$(nproc)" \
      pdo_pgsql pgsql gd bcmath zip intl sockets pcntl; \
    pie install phpredis/phpredis; \
    apk del .build-deps; \
    rm -rf /tmp/* /root/.config/pie /root/.cache

COPY --from=composer:2.11.4 /usr/bin/composer /usr/bin/composer
COPY --from=ghcr.io/roadrunner-server/roadrunner:3.5.1 /usr/bin/rr /usr/bin/rr

WORKDIR /var/www/laravel
RUN chown www-data:www-data /var/www/laravel

STOPSIGNAL SIGTERM
EXPOSE 8000

# ==============================================================================
# Development образ: код и vendor приходят с хоста
# ==============================================================================
FROM php-base AS development

# Xdebug включается через XDEBUG_MODE в api/.env
RUN set -eux; \
    apk add --no-cache --virtual .xdebug-build-deps $PHPIZE_DEPS linux-headers; \
    pie install xdebug/xdebug; \
    apk del .xdebug-build-deps; \
    rm -rf /tmp/* /root/.config/pie /root/.cache

COPY docker/php/php.ini /usr/local/etc/php/conf.d/local.ini

USER www-data

CMD ["rr", "serve", "-c", ".rr.yaml"]

# ==============================================================================
# Production образ: код и рабочие зависимости внутри
# ==============================================================================
FROM php-base AS production

COPY docker/php/php.prod.ini /usr/local/etc/php/conf.d/local.ini

# Зависимости отдельным слоем: он не пересобирается при правках кода
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-interaction --no-scripts --no-autoloader --no-progress

COPY . ./

# Код принадлежит root, писать приложение может только в storage и bootstrap/cache
RUN set -eux; \
    mkdir -p \
      bootstrap/cache \
      storage/app/private storage/app/public storage/logs \
      storage/framework/cache/data storage/framework/sessions storage/framework/views; \
    composer dump-autoload --no-dev --classmap-authoritative --no-scripts; \
    php artisan package:discover --ansi; \
    ln -s /var/www/laravel/storage/app/public public/storage; \
    chown -R www-data:www-data storage bootstrap/cache

USER www-data

CMD ["rr", "serve", "-c", ".rr.yaml"]

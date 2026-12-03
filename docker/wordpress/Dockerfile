FROM php:8.5-fpm

RUN apt-get update \
  && apt-get install -y --no-install-recommends curl tar gzip libzip-dev libpng-dev libjpeg-dev libfreetype6-dev autoconf g++ make \
  && docker-php-ext-configure gd --with-freetype --with-jpeg \
  && docker-php-ext-install -j"$(nproc)" mysqli gd zip \
  && pecl install xdebug \
  && docker-php-ext-enable xdebug \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html

RUN curl -L -o /tmp/wordpress.tar.gz https://wordpress.org/latest.tar.gz \
  && tar -xzf /tmp/wordpress.tar.gz -C /var/www/html --strip-components=1 \
  && rm /tmp/wordpress.tar.gz \
  && chown -R www-data:www-data /var/www/html

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh
COPY ensure-admin.php /usr/local/bin/ensure-admin.php
COPY php-custom.ini /usr/local/etc/php/conf.d/90-blueberry.ini

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["php-fpm"]

FROM phpmyadmin:latest

RUN apt-get update \
  && apt-get install -y --no-install-recommends curl unzip \
  && curl -L -o /tmp/boodark.zip https://github.com/adorade/boodark/archive/refs/heads/main.zip \
  && unzip /tmp/boodark.zip -d /tmp/boodark-src \
  && mkdir -p /var/www/html/themes \
  && cp -r /tmp/boodark-src/boodark-main/themes/boodark /var/www/html/themes/boodark \
  && rm -rf /var/lib/apt/lists/* /tmp/boodark.zip /tmp/boodark-src

COPY config.user.inc.php /etc/phpmyadmin/config.user.inc.php

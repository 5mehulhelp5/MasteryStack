ARG PHP_VERSION=8.3.37
FROM php:${PHP_VERSION}-fpm

ARG UID=1000
ARG GID=1000

COPY --from=ghcr.io/mlocati/php-extension-installer:2.13.4 /usr/bin/install-php-extensions /usr/local/bin/
COPY --from=composer:2.11.3 /usr/bin/composer /usr/local/bin/composer
COPY docker-entrypoint.sh /usr/local/bin/mastery-php-entrypoint
COPY runtime-info.php /usr/local/bin/mastery-runtime-info.php

RUN apt-get update && apt-get install -y --no-install-recommends \
        git unzip curl ca-certificates procps less nano nodejs npm msmtp-mta \
    && rm -rf /var/lib/apt/lists/*

# Relay php mail()/sendmail to local SMTP catcher (Mailpit default; MailHog compatible)
RUN printf 'defaults\nauth off\ntls off\naccount default\nhost mailpit\nport 1025\nfrom noreply@localhost\n' > /etc/msmtprc

# Common extensions for Magento 2, Laravel, Symfony, WordPress
RUN install-php-extensions \
        bcmath calendar exif ftp gd intl mysqli opcache pcntl pdo_mysql redis soap sockets sodium xsl zip \
        xdebug

# Run php-fpm workers as your host user, so files created in data/ stay yours
RUN set -eux; \
    getent group ${GID} >/dev/null || groupadd -g ${GID} dev; \
    GROUP_NAME=$(getent group ${GID} | cut -d: -f1); \
    useradd -m -u ${UID} -g ${GID} -s /bin/bash dev; \
    printf "[www]\nuser = dev\ngroup = %s\nclear_env = no\n" "$GROUP_NAME" > /usr/local/etc/php-fpm.d/zz-user.conf; \
    git config --system --add safe.directory '*'

ENV COMPOSER_MEMORY_LIMIT=-1
ENTRYPOINT ["mastery-php-entrypoint"]
CMD ["php-fpm"]
WORKDIR /var/www

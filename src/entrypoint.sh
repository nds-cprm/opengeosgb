#!/bin/bash

# Exit script in case of error
set -e

INVOKE_LOG_STDOUT=${INVOKE_LOG_STDOUT:-FALSE}
invoke () {
    if [ "$INVOKE_LOG_STDOUT" = 'true' ] || [ "$INVOKE_LOG_STDOUT" = 'True' ]
    then
        /usr/local/bin/invoke "$@"
    else
        /usr/local/bin/invoke "$@" > /tmp/invoke.log 2>&1
    fi
    echo "$* tasks done"
}

# Start cron service
# service cron restart

echo $"\n\n\n"
echo "-----------------------------------------------------"
echo "STARTING DJANGO ENTRYPOINT $(date)"
echo "-----------------------------------------------------"
HOME=/tmp

invoke update

# source $HOME/.bashrc
# source $HOME/.override_env

echo DOCKER_API_VERSION=$DOCKER_API_VERSION
echo POSTGRES_USER=$POSTGRES_USER
# Não imprima POSTGRES_PASSWORD, DATABASE_URL nem GEODATABASE_URL: as senhas iriam para o docker logs
echo SITEURL=$SITEURL
echo ALLOWED_HOSTS=$ALLOWED_HOSTS
echo GEOSERVER_PUBLIC_LOCATION=$GEOSERVER_PUBLIC_LOCATION

# invoke waitfordbs

# String de propósito: o "exec $cmd" no fim a separa em palavras, como antes
cmd="$*"

if [ "${IS_CELERY}" = "true" ]  || [ "${IS_CELERY}" = "True" ]
then
    echo "Executing Celery server $cmd for Production"
else

    invoke migrations
    invoke prepare

    if [ "${FORCE_REINIT}" = "true" ]  || [ "${FORCE_REINIT}" = "True" ] || [ ! -e "/mnt/volumes/statics/geonode_init.lock" ]; then
        invoke fixtures
        invoke initialized
        invoke updateadmin
    fi

    invoke statics
    # Apaga do /tmp os fixtures com credenciais (OAuth2 do GeoServer, admin), como no GeoNode master (#14811)
    invoke cleanup

    echo "Executing UWSGI server $cmd for Production"
fi

echo "-----------------------------------------------------"
echo "FINISHED DJANGO ENTRYPOINT --------------------------"
echo "-----------------------------------------------------"

# Run the CMD
echo "got command $cmd"
exec $cmd

FROM postgres:18-trixie
RUN apt-get update && apt-get install -y pgbackrest \
    && install -d -m 750 -o postgres -g postgres \
    /var/lib/pgbackrest
COPY pgbackrest.conf /etc/pgbackrest/
ENV PGBACKREST_STANZA=course
HEALTHCHECK --interval=2s CMD \
    psql -U postgres -Atqc 'SELECT NOT pg_is_in_recovery()' \
    | grep -qx t

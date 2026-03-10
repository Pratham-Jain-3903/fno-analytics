FROM postgres:18

# Default Postgres environment (can be overridden by docker-compose or env file)
ENV POSTGRES_USER=postgres
ENV POSTGRES_PASSWORD=postgres
ENV POSTGRES_DB=fno_analytics
# PG 18: data lives at /var/lib/postgresql/<major>/main — mount parent dir
ENV PGDATA=/var/lib/postgresql/18/main

# Copy initialization SQL scripts into the directory the official image runs
# during first startup. We copy any .sql files from the workspace's sql/ddl
# folder so the database is created and seeded automatically on first run.
COPY sql/ddl/*.sql /docker-entrypoint-initdb.d/

RUN chmod -R 755 /docker-entrypoint-initdb.d || true

EXPOSE 5432

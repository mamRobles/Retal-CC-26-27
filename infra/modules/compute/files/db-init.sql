-- Se ejecuta en cada arranque: todo es idempotente.
-- \getenv (psql 15+) lee las variables de entorno sin pasarlas por la línea de comandos.
\getenv retales_db RETALES_DB_NAME
\getenv materiales_db MATERIALES_DB_NAME
\getenv retales_pw RETALES_DB_PASSWORD
\getenv materiales_pw MATERIALES_DB_PASSWORD

SELECT 'CREATE ROLE retales_user LOGIN' WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'retales_user') \gexec
SELECT 'CREATE ROLE materiales_user LOGIN' WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'materiales_user') \gexec

-- Fijar la contraseña en cada arranque permite rotarla (secrets_version) sin tocar SQL.
ALTER ROLE retales_user WITH LOGIN PASSWORD :'retales_pw';
ALTER ROLE materiales_user WITH LOGIN PASSWORD :'materiales_pw';

-- En PostgreSQL 16+, para cambiar el dueño hay que poder "ser" el rol nuevo:
-- el admin (que creó los roles) se concede su pertenencia.
GRANT retales_user TO CURRENT_USER;
GRANT materiales_user TO CURRENT_USER;

ALTER DATABASE :"retales_db" OWNER TO retales_user;
ALTER DATABASE :"materiales_db" OWNER TO materiales_user;

-- Mínimo privilegio: cada usuario solo se conecta a SU base.
REVOKE CONNECT ON DATABASE :"retales_db" FROM PUBLIC;
REVOKE CONNECT ON DATABASE :"materiales_db" FROM PUBLIC;

-- Ser dueño de la base NO da permiso para crear tablas: las tablas viven en el esquema
-- "public", que en las bases creadas por Azure tiene otro dueño. Cada esquema pertenece
-- a su base, así que hay que conectarse a cada una.
\connect :"retales_db"
ALTER SCHEMA public OWNER TO retales_user;

\connect :"materiales_db"
ALTER SCHEMA public OWNER TO materiales_user;
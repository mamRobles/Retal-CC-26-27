\getenv db_name DB_NAME
\getenv db_user DB_USER
\getenv db_pw DB_PASSWORD

-- Crea el usuario del servicio si no existe (así se puede ejecutar más de una vez).
SELECT format('CREATE ROLE %I LOGIN', :'db_user') WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'db_user') \gexec
ALTER ROLE :"db_user" WITH LOGIN PASSWORD :'db_pw';
GRANT :"db_user" TO CURRENT_USER;

ALTER DATABASE :"db_name" OWNER TO :"db_user";
REVOKE CONNECT ON DATABASE :"db_name" FROM PUBLIC;

-- Ser dueño de la base no basta para crear tablas: también del esquema public.
\connect :"db_name"
ALTER SCHEMA public OWNER TO :"db_user";
-- Solo desarrollo local. En otros entornos los roles y contraseñas vienen del gestor de secretos.
-- Rol de la aplicación: sin superusuario y sujeto a RLS (ADR-005). Las migraciones le otorgan permisos.
CREATE ROLE minegocio_app LOGIN PASSWORD 'minegocio_app' NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE;

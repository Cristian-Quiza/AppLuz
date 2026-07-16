# Respaldos Supabase/PostgreSQL

Este proyecto debe respaldarse con `pg_dump`, no con migraciones. Las migraciones sirven para versionar cambios de esquema; el respaldo mensual debe incluir datos reales: viviendas, lecturas, facturas, pagos, usuarios, tarifas y configuraciones.

## Requisitos

Instala PostgreSQL Client Tools en Windows y confirma que estos comandos existan en PATH:

```powershell
pg_dump --version
pg_restore --version
psql --version
```

Si tu PostgreSQL local no usa `postgres:postgres@127.0.0.1:5432`, define la URL de mantenimiento antes de correr el backup:

```powershell
$env:LOCAL_POSTGRES_MAINTENANCE_URL = "postgresql://postgres:TU_PASSWORD@127.0.0.1:5432/postgres"
```

Para que la tarea mensual también tenga esa URL, crea este archivo fuera del repo:

```text
C:\SoftwareProyects\Personales\AppLuz\BackUpSupabase\backup.local.env
```

Contenido:

```text
LOCAL_POSTGRES_MAINTENANCE_URL=postgresql://postgres:TU_PASSWORD@127.0.0.1:5432/postgres
```

## Backup Manual

Desde la raíz del repo:

```powershell
.\scripts\backup-supabase-postgres.ps1
```

El script lee `backend/.env`, toma `DATABASE_URL` de Supabase y guarda archivos en:

```text
C:\SoftwareProyects\Personales\AppLuz\BackUpSupabase
```

Archivos generados por mes:

```text
portales_YYYY-MM.dump
portales_YYYY-MM.schema.sql
portales_YYYY-MM.counts.json
portales_YYYY-MM.backup.log
```

El `.dump` es el respaldo principal restaurable. El `.schema.sql` sirve para inspección humana. El `.counts.json` registra conteos de tablas críticas y resultado de validación.

## Registrar Tarea Mensual

Desde la raíz del repo:

```powershell
.\scripts\register-monthly-supabase-backup-task.ps1
```

Esto crea la tarea de Windows:

```text
PortalesParaiso-SupabaseBackup-Mensual
```

Frecuencia predeterminada: día 1 de cada mes a las 02:00.

Para consultar la tarea:

```powershell
schtasks /Query /TN PortalesParaiso-SupabaseBackup-Mensual /V /FO LIST
```

## Restaurar Manualmente En Otro PostgreSQL

Ejemplo:

```powershell
createdb portales_paraiso_restore
pg_restore --dbname="postgresql://postgres:TU_PASSWORD@127.0.0.1:5432/portales_paraiso_restore" --clean --if-exists --no-owner --no-acl "C:\SoftwareProyects\Personales\AppLuz\BackUpSupabase\portales_YYYY-MM.dump"
```

Para probar la app contra esa restauración, cambia temporalmente `backend/.env` a la URL local restaurada y levanta el backend. Luego verifica `/health`, login, viviendas, facturación y pagos.

## Notas De Seguridad

- No subas `BackUpSupabase` a GitHub: contiene datos personales y pagos.
- No guardes contraseñas nuevas en archivos versionados.
- Mantén al menos 24 respaldos mensuales.
- El script no borra respaldos antiguos hasta que un backup nuevo termina correctamente.

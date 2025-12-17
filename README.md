# PETFIND - Data Mart + MongoDB + Weka

## Contenido del repositorio
- `sql/oltp/`: tablas de la base transaccional (OLTP) usadas por el ETL.
- `sql/datamart/`: Data Mart (dimensiones + hecho) y ETL en SQL.
- `data/mongo/`: colecciones MongoDB en JSON.
- `weka/`: salidas de prediccion/clustering (CSV).

## Requisitos
- PostgreSQL 17
- (Opcional) MongoDB
- Power BI Desktop
- Weka

## Carga SQL
1. Ejecuta `sql/oltp/petfind2_oltp_schema.sql` en la base OLTP.
2. Ejecuta `sql/datamart/datamart_petfind_script/petfind_datamart.sql` en PETFIND2_DW.
3. (Opcional) Ejecuta `sql/datamart/quality_checks.sql`.

## MongoDB
Importa los JSON de `data/mongo/` a tus colecciones.

## Weka
Archivos en `weka/`.

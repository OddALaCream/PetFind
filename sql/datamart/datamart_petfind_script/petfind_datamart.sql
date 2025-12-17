-- PETFIND2_DW - Data Mart (Esquema Estrella)
-- Tablas: dim_tiempo, dim_dueno, dim_mascota, dim_veterinario, fact_consultas
-- Fuente OLTP: esquema oltp (PostgreSQL)

-- =========================
-- DDL (Data Mart)
-- =========================

CREATE TABLE IF NOT EXISTS dim_tiempo (
  id_tiempo        serial PRIMARY KEY,
  fecha            date NOT NULL UNIQUE,
  anio             int  NOT NULL,
  mes              int  NOT NULL,
  trimestre        int  NOT NULL,
  semana           int  NOT NULL,
  dia_semana       varchar(10) NOT NULL,
  es_fin_de_semana boolean NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_dueno (
  id_dueno_dw     serial PRIMARY KEY,
  id_dueno_src    int NOT NULL UNIQUE,
  nombre          varchar(100) NOT NULL,
  ci              varchar(30),
  direccion       varchar(200),
  fecha_registro  date
);

CREATE TABLE IF NOT EXISTS dim_mascota (
  id_mascota_dw    serial PRIMARY KEY,
  id_mascota_src   int NOT NULL UNIQUE,
  nombre           varchar(100) NOT NULL,
  especie          varchar(50) NOT NULL,
  raza             varchar(80),
  fecha_nacimiento date,
  peso             numeric(10,2),
  id_dueno_src     int NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_veterinario (
  id_veterinario_dw  serial PRIMARY KEY,
  id_veterinario_src int NOT NULL UNIQUE,
  nombre             varchar(100) NOT NULL,
  especialidad       varchar(80),
  contacto           varchar(200)
);

CREATE TABLE IF NOT EXISTS fact_consultas (
  id_fact             bigserial PRIMARY KEY,

  id_consulta_src     int NOT NULL UNIQUE,

  id_tiempo           int NOT NULL REFERENCES dim_tiempo(id_tiempo),
  id_mascota_dw       int NOT NULL REFERENCES dim_mascota(id_mascota_dw),
  id_dueno_dw         int NOT NULL REFERENCES dim_dueno(id_dueno_dw),
  id_veterinario_dw   int NOT NULL REFERENCES dim_veterinario(id_veterinario_dw),

  id_tratamiento_src  int,
  id_receta_src       int,

  fecha_consulta      date NOT NULL,
  motivo              text,
  diagnostico         text,

  tiene_receta        boolean NOT NULL,
  receta_costo_total  numeric(10,2) NOT NULL,
  productos_en_receta int NOT NULL
);

-- =========================
-- ETL (SQL)
-- =========================

-- TIEMPO
WITH bounds AS (
  SELECT MIN(c.fecha_consulta::date) AS dmin,
         COALESCE(MAX(c.fecha_consulta::date), CURRENT_DATE) AS dmax
  FROM oltp.consultas c
)
INSERT INTO dim_tiempo (fecha, anio, mes, trimestre, semana, dia_semana, es_fin_de_semana)
SELECT d::date,
       EXTRACT(YEAR  FROM d)::int,
       EXTRACT(MONTH FROM d)::int,
       EXTRACT(QUARTER FROM d)::int,
       EXTRACT(WEEK  FROM d)::int,
       TO_CHAR(d, 'Dy'),
       (EXTRACT(ISODOW FROM d) IN (6,7))
FROM bounds b,
     generate_series(b.dmin, b.dmax, interval '1 day') AS gs(d)
ON CONFLICT (fecha) DO NOTHING;

-- DUEÑO
INSERT INTO dim_dueno (id_dueno_src, nombre, ci, direccion, fecha_registro)
SELECT d.id_dueno, d.nombre, d.ci, d.direccion, d.fecha_registro
FROM oltp.duenos d
ON CONFLICT (id_dueno_src) DO UPDATE
SET nombre = EXCLUDED.nombre,
    ci = EXCLUDED.ci,
    direccion = EXCLUDED.direccion,
    fecha_registro = EXCLUDED.fecha_registro;

-- MASCOTA
INSERT INTO dim_mascota (id_mascota_src, nombre, especie, raza, fecha_nacimiento, peso, id_dueno_src)
SELECT m.id_mascota, m.nombre, m.especie, m.raza, m.fecha_nacimiento, m.peso, m.id_dueno
FROM oltp.mascotas m
ON CONFLICT (id_mascota_src) DO UPDATE
SET nombre = EXCLUDED.nombre,
    especie = EXCLUDED.especie,
    raza = EXCLUDED.raza,
    fecha_nacimiento = EXCLUDED.fecha_nacimiento,
    peso = EXCLUDED.peso,
    id_dueno_src = EXCLUDED.id_dueno_src;

-- VETERINARIO
INSERT INTO dim_veterinario (id_veterinario_src, nombre, especialidad, contacto)
SELECT v.id_veterinario, v.nombre, v.especialidad, (v.telefono || ' | ' || v.correo)
FROM oltp.veterinarios v
ON CONFLICT (id_veterinario_src) DO UPDATE
SET nombre = EXCLUDED.nombre,
    especialidad = EXCLUDED.especialidad,
    contacto = EXCLUDED.contacto;

-- HECHOS (CONSULTAS)
WITH
costos AS (
  SELECT r.id_receta,
         COALESCE(SUM(pr.cantidad * p.precio), 0)::numeric(10,2) AS receta_costo_total,
         COUNT(pr.id_producto)::int AS productos_en_receta
  FROM oltp.recetas r
  LEFT JOIN oltp.productos_recetas pr ON pr.id_receta = r.id_receta
  LEFT JOIN oltp.productos p          ON p.id_producto = pr.id_producto
  GROUP BY r.id_receta
),
cr AS (
  SELECT c.id_consulta AS id_consulta_src,
         t.id_tratamiento,
         r.id_receta,
         co.receta_costo_total,
         co.productos_en_receta
  FROM oltp.consultas c
  LEFT JOIN oltp.tratamientos t ON t.id_consulta = c.id_consulta
  LEFT JOIN oltp.recetas r      ON r.id_tratamiento = t.id_tratamiento
  LEFT JOIN costos  co          ON co.id_receta = r.id_receta
)
INSERT INTO fact_consultas (
  id_consulta_src, id_tiempo, id_mascota_dw, id_dueno_dw, id_veterinario_dw,
  id_tratamiento_src, id_receta_src, fecha_consulta, motivo, diagnostico,
  tiene_receta, receta_costo_total, productos_en_receta
)
SELECT
  c.id_consulta                                     AS id_consulta_src,
  dt.id_tiempo,
  dm.id_mascota_dw,
  dd.id_dueno_dw,
  dv.id_veterinario_dw,
  cr.id_tratamiento                                 AS id_tratamiento_src,
  cr.id_receta                                      AS id_receta_src,
  c.fecha_consulta::date                            AS fecha_consulta,
  c.motivo,
  c.diagnostico,
  (cr.id_receta IS NOT NULL)                        AS tiene_receta,
  COALESCE(cr.receta_costo_total,0)::numeric(10,2)  AS receta_costo_total,
  COALESCE(cr.productos_en_receta,0)::int           AS productos_en_receta
FROM oltp.consultas c
JOIN dim_tiempo      dt ON dt.fecha              = c.fecha_consulta::date
JOIN dim_mascota     dm ON dm.id_mascota_src     = c.id_mascota
JOIN dim_dueno       dd ON dd.id_dueno_src       = dm.id_dueno_src
JOIN dim_veterinario dv ON dv.id_veterinario_src = c.id_veterinario
LEFT JOIN cr            ON cr.id_consulta_src    = c.id_consulta
ON CONFLICT (id_consulta_src) DO UPDATE SET
  id_tiempo           = EXCLUDED.id_tiempo,
  id_mascota_dw       = EXCLUDED.id_mascota_dw,
  id_dueno_dw         = EXCLUDED.id_dueno_dw,
  id_veterinario_dw   = EXCLUDED.id_veterinario_dw,
  id_tratamiento_src  = EXCLUDED.id_tratamiento_src,
  id_receta_src       = EXCLUDED.id_receta_src,
  fecha_consulta      = EXCLUDED.fecha_consulta,
  motivo              = EXCLUDED.motivo,
  diagnostico         = EXCLUDED.diagnostico,
  tiene_receta        = EXCLUDED.tiene_receta,
  receta_costo_total  = EXCLUDED.receta_costo_total,
  productos_en_receta = EXCLUDED.productos_en_receta;

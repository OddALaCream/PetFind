-- Controles basicos de calidad (RF3) para PETFIND2_DW

-- 1) Unicidad de id_consulta_src
SELECT id_consulta_src, COUNT(*)
FROM fact_consultas
GROUP BY id_consulta_src
HAVING COUNT(*) > 1;

-- 2) Llaves no nulas
SELECT COUNT(*) AS nulos_claves
FROM fact_consultas
WHERE id_tiempo IS NULL
   OR id_mascota_dw IS NULL
   OR id_dueno_dw IS NULL
   OR id_veterinario_dw IS NULL;

-- 3) Duplicados exactos (por columnas principales)
SELECT id_tiempo, id_mascota_dw, id_veterinario_dw, fecha_consulta, motivo, diagnostico, COUNT(*)
FROM fact_consultas
GROUP BY id_tiempo, id_mascota_dw, id_veterinario_dw, fecha_consulta, motivo, diagnostico
HAVING COUNT(*) > 1;

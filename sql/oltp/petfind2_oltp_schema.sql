-- PETFIND2 (OLTP) - Esquema minimo utilizado por el ETL del Data Mart
-- PostgreSQL 17

CREATE SCHEMA IF NOT EXISTS oltp;

CREATE TABLE IF NOT EXISTS oltp.duenos (
  id_dueno       serial PRIMARY KEY,
  nombre         varchar(100) NOT NULL,
  ci             varchar(30),
  direccion      varchar(200),
  fecha_registro date
);

CREATE TABLE IF NOT EXISTS oltp.mascotas (
  id_mascota       serial PRIMARY KEY,
  nombre           varchar(100) NOT NULL,
  especie          varchar(50)  NOT NULL,
  raza             varchar(80),
  fecha_nacimiento date,
  peso             numeric(10,2),
  id_dueno         int NOT NULL REFERENCES oltp.duenos(id_dueno)
);

CREATE TABLE IF NOT EXISTS oltp.veterinarios (
  id_veterinario serial PRIMARY KEY,
  nombre         varchar(100) NOT NULL,
  especialidad   varchar(80),
  telefono       varchar(40),
  correo         varchar(120)
);

CREATE TABLE IF NOT EXISTS oltp.consultas (
  id_consulta     serial PRIMARY KEY,
  fecha_consulta  timestamp NOT NULL,
  motivo          text,
  diagnostico     text,
  id_mascota      int NOT NULL REFERENCES oltp.mascotas(id_mascota),
  id_veterinario  int NOT NULL REFERENCES oltp.veterinarios(id_veterinario)
);

CREATE TABLE IF NOT EXISTS oltp.tratamientos (
  id_tratamiento serial PRIMARY KEY,
  id_consulta    int NOT NULL REFERENCES oltp.consultas(id_consulta)
);

CREATE TABLE IF NOT EXISTS oltp.recetas (
  id_receta      serial PRIMARY KEY,
  id_tratamiento int NOT NULL REFERENCES oltp.tratamientos(id_tratamiento)
);

CREATE TABLE IF NOT EXISTS oltp.productos (
  id_producto serial PRIMARY KEY,
  nombre      varchar(120) NOT NULL,
  precio      numeric(10,2) NOT NULL
);

CREATE TABLE IF NOT EXISTS oltp.productos_recetas (
  id_receta    int NOT NULL REFERENCES oltp.recetas(id_receta),
  id_producto  int NOT NULL REFERENCES oltp.productos(id_producto),
  cantidad     int NOT NULL,
  PRIMARY KEY (id_receta, id_producto)
);

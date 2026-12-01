-- Base de datos de RadioU: Plataforma de la emisora universitaria.
-- Se ejecuta solo la primera vez que PostgreSQL arranca con el volumen vacio.

-- Programas
CREATE TABLE IF NOT EXISTS items (
  id        SERIAL PRIMARY KEY,
  nombre    TEXT NOT NULL,          -- Programa
  detalle   TEXT NOT NULL,          -- Horario
  categoria TEXT NOT NULL,          -- Formato
  cantidad  NUMERIC(14,2) NOT NULL   -- Solicitudes recibidas
);

-- Solicitudes musicales
CREATE TABLE IF NOT EXISTS registros (
  id      SERIAL PRIMARY KEY,
  item_id INTEGER REFERENCES items(id),
  persona TEXT NOT NULL,            -- Oyente y canción
  monto   NUMERIC(14,2),
  fecha   TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO items (nombre, detalle, categoria, cantidad) VALUES
  ('Despertar Universitario', 'Lunes a viernes 6:00', 'Magazín', 12),
  ('Rock en la U', 'Martes 18:00', 'Musical', 30),
  ('Voces del campus', 'Miércoles 12:00', 'Entrevistas', 4),
  ('Salsa con sabor', 'Viernes 17:00', 'Musical', 45),
  ('Ciencia al aire', 'Jueves 10:00', 'Divulgación', 2);

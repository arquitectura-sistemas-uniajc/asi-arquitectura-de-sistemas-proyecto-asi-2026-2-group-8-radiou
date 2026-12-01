# ADR 0004 — Qué se cachea y qué no

- **Estado:** Aceptado
- **Fecha:** 2026-11-24

## Contexto
Algunos contenidos de RadioU no cambian nunca una vez publicados (un episodio). Otros cambian a cada minuto (el contador de solicitudes y reproducciones). Cachear lo equivocado muestra datos viejos; no cachear lo correcto dispara el costo y la carga.

## Decisión
| Contenido | ¿Se cachea? | Dónde y cuánto tiempo | Por qué |
|---|---|---|---|
| Archivos de audio (`.mp3`) | **Sí** | CloudFront, TTL de 1 año. El nombre lleva un identificador único (`ep-123-v1.mp3`) | No cambian después de publicarse; es lo que más pesa y lo que más ahorra |
| Portadas e imágenes de los programas | Sí | CloudFront, 1 día | Cambian muy poco |
| `estilos.css`, `app.js` | Sí | Navegador, 1 hora | Estáticos; cambian solo con un despliegue |
| `index.html` | Poco | `no-cache`: el navegador revalida | Si se cachea mucho, el usuario no ve el despliegue nuevo |
| `GET /api/items` (programación) | Sí, corto | Nginx, 60 s | Se lee mucho y cambia poco; 60 s de desfase es aceptable |
| `GET /api/info` (textos del dominio) | Sí | Nginx, 10 min | Casi estático |
| `GET /api/registros`, `GET /api/resumen` | **No** | — | Muestran lo último que pasó (solicitudes y reproducciones); un dato viejo confunde |
| `POST /api/registros` (pedir canción, registrar reproducción, publicar episodio) | **No** | — | Son escrituras: cachearlas haría que se perdieran registros |
| `GET /api/health` | **No** | — | Tiene que reflejar el estado real de la API y la base en ese instante |
| URLs prefirmadas para subir audio | **No** | — | Son de un solo uso, personales y vencen en minutos |

## Alternativas descartadas
- **Redis delante de la API:** otro contenedor en una t3.micro para unos pocos usuarios; no se justifica todavía.
- **Cachear toda la API en CloudFront:** se servirían contadores viejos y escrituras repetidas.

## RNF que la justifica
- **RNF-01 (API p95 ≤ 300 ms):** la caché de `/api/items` quita carga a la base.
- **RNF-03 (≥ 90 % de aciertos):** el TTL largo del audio.
- **RNF-06 (Costo):** menos tráfico al origen.

## Evento que obligaría a revertirla
Si la programación tiene que verse en tiempo real (por ejemplo, un cambio de programa al aire), se quita la caché de `/api/items`. Si las lecturas de la API pasan del RNF-01 a pesar de la caché de Nginx, se agrega Redis.

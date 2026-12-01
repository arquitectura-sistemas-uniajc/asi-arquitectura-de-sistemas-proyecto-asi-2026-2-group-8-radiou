# Requisitos no funcionales — RadioU

Cada RNF tiene cinco partes: **atributo**, **métrica**, **umbral numérico**, **condición de carga** y **cómo se verifica**.

| # | Atributo | Métrica | Umbral | Condición de carga | Verificación |
|---|---|---|---|---|---|
| RNF-01 | Rendimiento (API) | Tiempo de respuesta p95 de `GET /api/items` (programas) y `GET /api/registros` | p95 ≤ 300 ms | 50 usuarios concurrentes durante 5 min, con la API y la base en la t3.micro | k6 (`k6 run --vus 50 --duration 5m`) contra `http://IP/api/items`; se lee `http_req_duration p(95)` |
| RNF-02 | Rendimiento (entrega de audio) | Tiempo hasta el primer byte (TTFB) de un episodio desde CloudFront | p95 ≤ 1 s para oyentes en Cali | Episodio de 40 MB ya en caché del borde, 100 descargas en 10 min | `curl -o /dev/null -w "%{time_starttransfer}"` repetido 100 veces desde dentro y fuera del campus; se calcula el p95 |
| RNF-03 | Escalabilidad | Bytes de audio que transfiere la EC2 y tasa de aciertos de caché de CloudFront | 0 bytes de audio servidos por la EC2; ≥ 90 % de aciertos en CloudFront | 1.000 oyentes descargan el mismo episodio de 40 MB en un mes (40 GB) | Métricas de CloudFront (*Cache statistics → Hit ratio*) y logs de Nginx sin peticiones a archivos `.mp3` |
| RNF-04 | Disponibilidad | % de respuestas 200 de `GET /api/health` | ≥ 99 % en horario de emisión (lun–vie, 6:00–22:00) | Operación normal, una sola instancia | Script con `curl` cada 5 min (o UptimeRobot); se cuentan las respuestas 200 sobre el total |
| RNF-05 | Seguridad (aislamiento) | Puertos alcanzables desde internet | Solo el 80 y el 22 (este desde la IP del administrador). 3000 y 5432: 0 % alcanzables | Cualquier momento con la instancia encendida | `curl -m 5 http://IP:3000` → timeout; `Test-NetConnection IP -Port 5432` → `False`; `docker compose port api 3000` sin puerto |
| RNF-06 | Costo | Costo mensual de la cuenta AWS (EC2 + EBS + IP pública + S3 + CloudFront) | ≤ 2 USD/mes | EC2 encendida ≤ 40 h/mes y 1.000 oyentes × 40 MB (40 GB) por CloudFront | Billing → Bills cada semana, presupuesto de AWS Budgets y el cálculo de `despliegue.md` |
| RNF-07 | Recuperación | RTO (tiempo para volver a servir) y RPO (datos que se pueden perder) | RTO ≤ 30 min; RPO ≤ 24 h para la base. Audio: RPO 0, porque S3 guarda cada archivo con 11 nueves de durabilidad | Pérdida total de la EC2 o del volumen de la base | Simulacro: instancia nueva con `infra/nube/user-data.sh`, `docker compose up -d --build`, restaurar el último `pg_dump` diario y cronometrar hasta que `/api/health` dé 200 |
| RNF-08 | Seguridad (secretos) | Secretos versionados en el repositorio | 0 archivos `.env`, `.pem` o claves reales en el historial | Cada pull request a `main` | Búsqueda en GitHub (tecla `t`) de `.env` y `.pem`, y `git log --all -- '*.env' '*.pem'` sin resultados |

## Notas
- **RNF-03 y RNF-06** son el corazón del reto (ver [ADR 0003](adr/0003-audio-en-s3-con-cloudfront.md)). El audio nunca pasa por la EC2.
- **RNF-07:** el RPO de 24 h sale del `pg_dump` diario. El audio no se pierde porque vive en S3, no en la instancia.

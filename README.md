# RadioU · Grupo 8

Plataforma de la emisora universitaria de la UNIAJC: transmite en vivo, publica los programas grabados como podcast, muestra la programación y registra las reproducciones. El reto es que **el audio pesa**: se guarda en S3 y se entrega por CloudFront para controlar el costo de la transferencia de salida.

Arquitectura de Sistemas · UNIAJC · 2026-2

## Integrantes
| Nombre | Usuario de GitHub |
|---|---|
| Sebastián Rodas Colimba | [@Srodasc](https://github.com/Srodasc) |
| Nasly Rodríguez | [@NaslyRodriguez](https://github.com/NaslyRodriguez) |

## Documentación
- Requisitos no funcionales: [docs/rnf.md](docs/rnf.md)
- Diagramas (draw.io, `.drawio` + `.png`):
  - C1 Contexto: [c1-contexto.drawio](docs/arquitectura/c1-contexto.drawio) · [c1-contexto.png](docs/arquitectura/c1-contexto.png)
  - C2 Contenedores: [c2-contenedores.drawio](docs/arquitectura/c2-contenedores.drawio) · [c2-contenedores.png](docs/arquitectura/c2-contenedores.png)
  - C3 Componentes de la API: [c3-componentes.drawio](docs/arquitectura/c3-componentes.drawio) · [c3-componentes.png](docs/arquitectura/c3-componentes.png)
  - Despliegue: [despliegue.drawio](docs/arquitectura/despliegue.drawio) · [despliegue.png](docs/arquitectura/despliegue.png)
  - Plan de red: [red.drawio](docs/arquitectura/red.drawio) · [red.png](docs/arquitectura/red.png) · [red.md](docs/arquitectura/red.md)
- Decisiones de arquitectura (ADR):
  - [0001 — Una EC2 con Docker Compose](docs/adr/0001-una-ec2-con-docker-compose.md)
  - [0002 — Proxy único y redes segmentadas](docs/adr/0002-proxy-unico-y-redes-segmentadas.md)
  - [0003 — Reto: audio en S3 con CloudFront](docs/adr/0003-audio-en-s3-con-cloudfront.md)
  - [0004 — Qué se cachea y qué no](docs/adr/0004-que-se-cachea.md)
- Evidencia del despliegue en AWS: [docs/despliegue.md](docs/despliegue.md)
- Manual del paquete: [MANUAL.md](MANUAL.md)

## Estructura del proyecto
```text
.
├── README.md                     ← este archivo: integrantes, enlaces y estructura
├── MANUAL.md                     ← manual del paquete (local, nube, pruebas)
├── docker-compose.yml            ← proxy + api + db y las redes publica / aplicacion / datos
├── .env.example                  ← variables de ejemplo (el .env real NO se sube)
├── .gitignore                    ← excluye .env, *.pem, node_modules
├── src/                          ← código de la aplicación
│   ├── web/                      ← interfaz estática servida por Nginx
│   │   ├── index.html
│   │   ├── app.js
│   │   └── estilos.css
│   ├── api/                      ← API REST (Node.js 24 + Express 5)
│   │   ├── Dockerfile
│   │   ├── package.json
│   │   └── src/
│   │       ├── index.js          ← rutas /api/health, /api/items, /api/registros…
│   │       ├── db.js             ← conexión a PostgreSQL (pg Pool)
│   │       └── dominio.json      ← textos y reglas del dominio RadioU
│   └── db/
│       └── init.sql              ← tablas y datos iniciales de PostgreSQL 17
├── infra/                        ← infraestructura
│   ├── nginx/
│   │   └── nginx.conf            ← proxy inverso: único puerto publicado (80)
│   └── nube/
│       └── user-data.sh          ← script de arranque de la EC2 (instala Docker)
└── docs/                         ← documentación de arquitectura
    ├── rnf.md                    ← 8 requisitos no funcionales medibles
    ├── despliegue.md             ← despliegue en AWS, SG, pruebas de aislamiento y costo
    ├── aws-cuenta.md             ← documentación de la cuenta AWS del grupo
    ├── adr/                      ← decisiones de arquitectura
    │   ├── 0001-una-ec2-con-docker-compose.md
    │   ├── 0002-proxy-unico-y-redes-segmentadas.md
    │   ├── 0003-audio-en-s3-con-cloudfront.md      ← reto del proyecto
    │   └── 0004-que-se-cachea.md
    ├── arquitectura/             ← diagramas draw.io (.drawio editable + .png)
    │   ├── c1-contexto.drawio / .png
    │   ├── c2-contenedores.drawio / .png
    │   ├── c3-componentes.drawio / .png
    │   ├── despliegue.drawio / .png
    │   ├── red.drawio / .png
    │   └── red.md                ← plan de red: VPC, subredes, rutas y reglas
    ├── despliegue/               ← capturas de la evidencia en AWS
    │   ├── resource-map.png
    │   ├── compose-ps.png
    │   ├── prueba-health.png     ← /api/health → 200
    │   ├── prueba-3000.png       ← puerto 3000 → timeout
    │   ├── prueba-5432.png       ← puerto 5432 → False
    │   ├── stopped.png
    │   └── billing.png
    └── evidencias/               ← reconocimiento inicial de la cuenta AWS
```

## Ejecutar
```bash
cp .env.example .env     # cambiar DB_PASSWORD
docker compose up -d --build
curl http://localhost:8080/api/health
```

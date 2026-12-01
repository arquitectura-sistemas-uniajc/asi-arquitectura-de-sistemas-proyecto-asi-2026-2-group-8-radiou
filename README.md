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

## Ejecutar
```bash
cp .env.example .env     # cambiar DB_PASSWORD
docker compose up -d --build
curl http://localhost:8080/api/health
```

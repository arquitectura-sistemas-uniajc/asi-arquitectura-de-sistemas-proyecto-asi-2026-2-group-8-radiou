# ADR 0001 — Desplegar la aplicación en una sola EC2 con Docker Compose

- **Estado:** Aceptado
- **Fecha:** 2026-11-24

## Contexto
RadioU tiene tres contenedores: `proxy` (Nginx), `api` (Node.js + Express) y `db` (PostgreSQL 17). El grupo tiene dos integrantes y créditos limitados. El sistema se usa en clases, pruebas y la sustentación.

## Decisión
Correr los tres contenedores con el mismo `docker-compose.yml` de local en una sola instancia EC2 t3.micro (Ubuntu 24.04), en la subred pública de `RadioU-vpc`. La instancia se **detiene** (no se termina) cuando no se usa.

## Alternativas descartadas
- **ECS Fargate + RDS:** RDS solo ya cuesta más de 12 USD/mes encendido. No cumple el RNF-06 (≤ 2 USD/mes).
- **Elastic Beanstalk:** esconde la VPC y el grupo de seguridad, que el curso pide diseñar y justificar.
- **EKS (Kubernetes):** el plano de control cobra unos 73 USD/mes. Es desproporcionado para tres contenedores.

## RNF que la justifica
- **RNF-06 (Costo):** ≤ 2 USD/mes.
- **RNF-07 (Recuperación):** con `user-data.sh` y el Compose se reconstruye todo en menos de 30 min.

## Evento que obligaría a revertirla
Si la disponibilidad exigida pasa del 99 % (RNF-04), o si la API no sostiene el RNF-01 con réplicas en la misma máquina, una sola instancia se vuelve un punto único de falla. En ese caso: varias instancias detrás de un balanceador y la base en RDS, en la subred privada.

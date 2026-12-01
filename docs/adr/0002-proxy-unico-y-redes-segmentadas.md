# ADR 0002 — Nginx como único puerto publicado y tres redes Docker segmentadas

- **Estado:** Aceptado
- **Fecha:** 2026-11-24

## Contexto
La API escucha en el 3000 y PostgreSQL en el 5432. Si se publican, cualquiera en internet podría atacarlos directamente, aunque no conozca la clave.

## Decisión
- Solo el `proxy` (Nginx) publica un puerto: `${PUERTO_WEB}:80` (80 en la EC2). Sirve `src/web` y reenvía `/api/` a `api:3000`.
- Tres redes Docker, equivalentes a las tres capas de una VPC:
  - `publica`: solo el proxy.
  - `aplicacion` (`internal: true`): proxy y API.
  - `datos` (`internal: true`): API y base.
- El proxy **no** llega a la base (no comparten red), y la API no tiene salida a internet.
- El grupo de seguridad `RadioU-web-SG` solo abre el 80 (0.0.0.0/0) y el 22 (IP del administrador).
- Son **dos barreras**: si se quitara solo la del grupo de seguridad, el 3000 y el 5432 seguirían cerrados porque Docker no los publica. Si se quitara solo la de Docker (con un `ports:`), el grupo de seguridad seguiría bloqueándolos.

## Alternativas descartadas
- **Publicar la API en el 3000:** es más simple, pero abre otro puerto y deja la API sin una capa delante.
- **Application Load Balancer:** unos 16 USD/mes fijos. Rompe el RNF-06.
- **Una sola red Docker para todo:** el proxy podría conectarse a la base. Viola el mínimo privilegio.

## RNF que la justifica
- **RNF-05 (Seguridad):** el 3000 y el 5432 no son alcanzables desde internet.
- **RNF-06 (Costo):** no se paga un balanceador.

## Evento que obligaría a revertirla
Si se agregan réplicas en varias instancias (reversión del ADR 0001), el balanceo pasa a un ALB. Si se usa un dominio propio con HTTPS, se abre el 443 con un certificado.

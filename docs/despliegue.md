# Despliegue en AWS

- **Región:** us-east-1 (N. Virginia)
- **Fecha del despliegue:** 2026-11-24
- **Recursos:** radiou-vpc, sg-radiou-web, radiou-web (t3.micro, Ubuntu 24.04, 10 GiB gp3), par de llaves kp-radiou
- **Estado actual:** detenida (la IP pública cambia cada vez que se enciende)

> ✏️ Completar los campos `<...>` y verificar los nombres contra la consola.

## Arquitectura de despliegue
![Diagrama de despliegue](arquitectura/despliegue.png)

Fuente editable: [despliegue.drawio](arquitectura/despliegue.drawio). Muestra la VPC, las subredes, la EC2, las tres redes Docker y los contenedores `proxy`, `api` y `db` con sus puertos.

## Grupo de seguridad `sg-radiou-web`
| Tipo | Puerto | Origen | Justificación |
|---|---|---|---|
| HTTP | 80 | 0.0.0.0/0 | Única entrada pública: los usuarios llegan a la web y a `/api/` a través del proxy Nginx (ADR 0002, RNF-05) |
| SSH | 22 | `<IP del administrador>/32` (My IP) | Solo el equipo del administrador opera el servidor; SSH abierto a todo internet recibe ataques de fuerza bruta |

No hay reglas para el 3000 ni para el 5432. Además, Docker no publica esos puertos: son dos barreras.

## Prueba de aislamiento
| Prueba | Resultado esperado | Resultado obtenido | Captura |
|---|---|---|---|
| `curl http://<IP>/api/health` | 200 OK | `<HTTP/1.1 200 OK {"estado":"ok",...}>` | ![](despliegue/prueba-health.png) |
| `curl -m 5 <IP>:3000` | timeout | `<Connection timed out>` | ![](despliegue/prueba-3000.png) |
| `Test-NetConnection <IP> -Port 5432` | False | `<TcpTestSucceeded : False>` | ![](despliegue/prueba-5432.png) |

## Evidencia
- Resource map de la VPC: ![](despliegue/resource-map.png)
- docker compose ps: ![](despliegue/compose-ps.png)
- Instancia detenida: ![](despliegue/stopped.png)

## Costo
Precios de us-east-1: t3.micro 0,0104 USD/h; IPv4 pública 0,005 USD/h (solo mientras está encendida); EBS gp3 0,08 USD por GB al mes.

| Escenario | Cálculo | Costo mensual |
|---|---|---|
| Encendida 24/7 | 0,0104 × 730 + 0,005 × 730 + 10 × 0,08 | ≈ **12,04 USD** |
| Uso real: 40 h/mes | 0,0104 × 40 + 0,005 × 40 + 10 × 0,08 | ≈ **1,42 USD** |
| Detenida todo el mes | Solo el disco EBS: 10 × 0,08 | ≈ **0,80 USD** |
| Audio: 1.000 oyentes × 40 MB por CloudFront | 40 GB, dentro del TB gratis de CloudFront (ADR 0003) | ≈ **0,00 USD** |

**Gastado a la fecha (Billing → Bills):** `<USD ___ al 2026-12-01>`

**Comparación con el RNF-06 (≤ 2 USD/mes):** con el uso real (≈ 1,42 USD) y detenida (≈ 0,80 USD) **cumple**. Encendida 24/7 (≈ 12 USD) **no cumple**; por eso se detiene al terminar cada sesión. Si el audio se sirviera desde la EC2 en vez de CloudFront, 1 TB de oyentes costaría unos 81 USD (ADR 0003).

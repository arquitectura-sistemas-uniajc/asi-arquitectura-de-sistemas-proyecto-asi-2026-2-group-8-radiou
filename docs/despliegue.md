# Despliegue en AWS

- **Región:** us-east-2 (Ohio)
- **Fecha del despliegue:** 2026-11-24 (VPC, SG e instancia) · aplicación levantada y probada el 2026-12-01
- **Cuenta:** cuenta personal de Sebastián Rodas (546016014605). La cuenta del grupo (ASI-G04) no permitió acceso a la consola para usuarios IAM (ver `docs/aws-cuenta.md`). La región us-east-1 no está habilitada en esta cuenta, por eso se usó us-east-2
- **Recursos:** RadioU-vpc (vpc-08dda798d34dc3f76, 10.0.0.0/16), RadioU-web-SG (sg-03530130b502902b9), instancia i-0e2e2bdbdea954bff (t3.micro, Ubuntu 24.04, IP privada 10.0.5.104, subred RadioU-subnet-public1-us-east-2a), par de llaves RadioU-KP
- **Estado actual:** detenida (la IP pública cambia cada vez que se enciende)

> IP pública usada en las pruebas: **3.142.173.25** (cambia cada vez que la instancia se enciende).

## Arquitectura de despliegue
![Diagrama de despliegue](arquitectura/despliegue.png)

Fuente editable: [despliegue.drawio](arquitectura/despliegue.drawio). Muestra la VPC, las subredes, la EC2, las tres redes Docker y los contenedores `proxy`, `api` y `db` con sus puertos.

## Grupo de seguridad `RadioU-web-SG`
| Tipo | Puerto | Origen | Justificación |
|---|---|---|---|
| HTTP | 80 | 0.0.0.0/0 | Única entrada pública: los usuarios llegan a la web y a `/api/` a través del proxy Nginx (ADR 0002, RNF-05) |
| SSH | 22 | 179.238.3.208/32 (IP del administrador) | Solo el equipo del administrador opera el servidor; SSH abierto a todo internet recibe ataques de fuerza bruta |

No hay reglas para el 3000 ni para el 5432. Además, Docker no publica esos puertos: son dos barreras.

## Prueba de aislamiento
| Prueba | Resultado esperado | Resultado obtenido | Captura |
|---|---|---|---|
| `curl -i http://3.142.173.25/api/health` | 200 OK | `HTTP/1.1 200 OK` · `{"estado":"ok"}` ✅ | ![](despliegue/prueba-health.png) |
| `curl -m 5 http://3.142.173.25:3000/api/health` | timeout | `Connection timed out after 5016 milliseconds` ✅ | ![](despliegue/prueba-3000.png) |
| `Test-NetConnection 3.142.173.25 -Port 5432` | False | `TcpTestSucceeded : False` ✅ | ![](despliegue/prueba-5432.png) |

## Evidencia
- Resource map de la VPC: ![](despliegue/resource-map.png)
- docker compose ps: ![](despliegue/compose-ps.png)
- Instancia detenida: ![](despliegue/stopped.png)

## Costo
Precios de us-east-2: t3.micro 0,0104 USD/h; IPv4 pública 0,005 USD/h (solo mientras está encendida); EBS gp3 0,08 USD por GB al mes.

| Escenario | Cálculo | Costo mensual |
|---|---|---|
| Encendida 24/7 | 0,0104 × 730 + 0,005 × 730 + 10 × 0,08 | ≈ **12,04 USD** |
| Uso real: 40 h/mes | 0,0104 × 40 + 0,005 × 40 + 10 × 0,08 | ≈ **1,42 USD** |
| Detenida todo el mes | Solo el disco EBS: 10 × 0,08 | ≈ **0,80 USD** |
| Audio: 1.000 oyentes × 40 MB por CloudFront | 40 GB, dentro del TB gratis de CloudFront (ADR 0003) | ≈ **0,00 USD** |

**Gastado a la fecha (Billing → Cost Explorer, 2026-12-01):** **0,00 USD** (cuenta en plan gratuito / créditos). ![](despliegue/billing.png)

**Comparación con el RNF-06 (≤ 2 USD/mes):** con el uso real (≈ 1,42 USD) y detenida (≈ 0,80 USD) **cumple**. Encendida 24/7 (≈ 12 USD) **no cumple**; por eso se detiene al terminar cada sesión. Si el audio se sirviera desde la EC2 en vez de CloudFront, 1 TB de oyentes costaría unos 81 USD (ADR 0003).

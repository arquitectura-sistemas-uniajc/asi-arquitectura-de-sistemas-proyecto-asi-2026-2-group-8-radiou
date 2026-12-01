# Plan de red — RadioU

Diagrama: [red.drawio](red.drawio) · ![Plan de red](red.png)

> ⚠️ Antes de entregar: comparen los CIDR, los nombres y la zona con la consola (VPC → Your VPCs → Resource map, y EC2 → Security Groups). Si el asistente creó la subred pública como `10.0.0.0/20`, corrijan este archivo y el diagrama.

## VPC y subredes (AWS)

| Recurso | Valor | Para qué |
|---|---|---|
| VPC | `radiou-vpc` · 10.0.0.0/16 · us-east-1 | Red aislada del proyecto |
| Subred pública | 10.0.1.0/24 · us-east-1a · IP pública automática | Aloja la EC2 `radiou-web` |
| Subred privada | 10.0.2.0/24 · us-east-1a | Sin recursos; reservada para la base si pasa a RDS (ADR 0001) |
| Internet Gateway | `radiou-igw` | Entrada y salida a internet de la subred pública |
| NAT Gateway | Ninguno | Cobra por hora; la subred privada no necesita salir a internet |

## Tablas de rutas

| Tabla | Destino | Objetivo | Asociada a |
|---|---|---|---|
| pública | 10.0.0.0/16 | local | Subred pública |
| pública | 0.0.0.0/0 | `radiou-igw` | Subred pública. **Esta ruta es la que la hace pública** |
| privada | 10.0.0.0/16 | local | Subred privada (sin ruta a internet) |

## Redes dentro de la EC2 (Docker)

| Red Docker | `internal` | Contenedores | Equivale a |
|---|---|---|---|
| `publica` | no | proxy | Subred pública |
| `aplicacion` | **sí** | proxy, api | Subred privada de aplicación |
| `datos` | **sí** | api, db | Subred privada de datos |

## Una regla por cada comunicación

| # | Origen → Destino | Puerto | Dónde se controla | Acción | Justificación |
|---|---|---|---|---|---|
| R1 | Internet 0.0.0.0/0 → EC2 | TCP 80 | SG `sg-radiou-web`, entrada | Permitir | Los usuarios entran a la web y a `/api/` por el proxy, el único puerto publicado (ADR 0002) |
| R2 | IP del administrador/32 → EC2 | TCP 22 | SG `sg-radiou-web`, entrada | Permitir | Solo el equipo del administrador entra por SSH a operar Docker |
| R3 | proxy → api | TCP 3000 | Red Docker `aplicacion` | Permitir | El proxy reenvía `/api/`. La API no tiene `ports:` |
| R4 | api → db | TCP 5432 | Red Docker `datos` | Permitir | Solo la API consulta la base. La db no tiene `ports:` |
| R5 | proxy → db | TCP 5432 | Redes Docker | Imposible | No comparten red: el proxy no puede ni resolver `db` |
| R6 | api → internet | Cualquiera | Red `aplicacion` con `internal: true` | Imposible | Si la API fuera comprometida, no podría sacar datos hacia afuera |
| R7 | Internet → EC2 TCP 3000, 5432 y otros | — | SG (no hay regla) + Docker (no publica) | Denegar | Dos barreras: `curl IP:3000` → timeout; `Test-NetConnection IP -Port 5432` → `False` |
| R8 | EC2 → Internet | Todo, salida | SG `sg-radiou-web`, salida | Permitir | apt y Docker Hub (solo el proxy y el host usan la salida) |
| R9 | Oyente → CloudFront → S3 | TCP 443 HTTPS | Fuera de la VPC; política del bucket con OAC | Permitir solo a CloudFront | El audio no pasa por la VPC. El bucket bloquea el acceso público y solo CloudFront lo lee (ADR 0003). *Se crea en la siguiente fase* |

## La base de datos no tiene camino desde internet
1. El servicio `db` no tiene `ports:`, y la red `datos` es interna.
2. El grupo de seguridad no tiene regla para el 5432.
3. Ni siquiera el proxy llega a la base. Solo la API, por la red `datos`.

**Si se quitara solo una barrera:** sin la regla del SG pero con Docker sin publicar, el 5432 sigue cerrado. Con un `ports: 5432:5432` en el Compose pero sin regla en el SG, también sigue cerrado desde internet, aunque quedaría expuesto a cualquier otra máquina de la VPC. Por eso se mantienen las dos.

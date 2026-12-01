# Plan de red — RadioU

Diagrama: [red.drawio](red.drawio) · ![Plan de red](red.png)

> Valores tomados de la cuenta real con `aws ec2 describe-subnets` y `describe-security-groups` (2026-12-01).

## VPC y subredes (AWS)

| Recurso | Valor | Para qué |
|---|---|---|
| VPC | `RadioU-vpc` · 10.0.0.0/16 · us-east-2 | Red aislada del proyecto |
| Subred pública 1 | `RadioU-subnet-public1-us-east-2a` · 10.0.0.0/20 | Aloja la EC2 (IP privada 10.0.5.104) |
| Subred pública 2 | `RadioU-subnet-public2-us-east-2b` · 10.0.16.0/20 | Sin recursos; segunda zona para un balanceador futuro |
| Subred privada 1 | `RadioU-subnet-private1-us-east-2a` · 10.0.128.0/20 | Sin recursos; reservada para la base si pasa a RDS (ADR 0001) |
| Subred privada 2 | `RadioU-subnet-private2-us-east-2b` · 10.0.144.0/20 | Sin recursos; segunda zona para RDS Multi-AZ |
| Internet Gateway | `RadioU-igw` | Entrada y salida a internet de la subred pública |
| NAT Gateway | Ninguno | Cobra por hora; la subred privada no necesita salir a internet |

## Tablas de rutas

| Tabla | Destino | Objetivo | Asociada a |
|---|---|---|---|
| `RadioU-rtb-public` | 10.0.0.0/16 | local | Subredes públicas 1 y 2 |
| `RadioU-rtb-public` | 0.0.0.0/0 | `RadioU-igw` | Subredes públicas. **Esta ruta es la que las hace públicas** |
| `RadioU-rtb-private1-us-east-2a` | 10.0.0.0/16 | local | Subred privada 1 (sin ruta a internet) |
| `RadioU-rtb-private2-us-east-2b` | 10.0.0.0/16 | local | Subred privada 2 (sin ruta a internet) |

## Redes dentro de la EC2 (Docker)

| Red Docker | `internal` | Contenedores | Equivale a |
|---|---|---|---|
| `publica` | no | proxy | Subred pública |
| `aplicacion` | **sí** | proxy, api | Subred privada de aplicación |
| `datos` | **sí** | api, db | Subred privada de datos |

## Una regla por cada comunicación

| # | Origen → Destino | Puerto | Dónde se controla | Acción | Justificación |
|---|---|---|---|---|---|
| R1 | Internet 0.0.0.0/0 → EC2 | TCP 80 | SG `RadioU-web-SG`, entrada | Permitir | Los usuarios entran a la web y a `/api/` por el proxy, el único puerto publicado (ADR 0002) |
| R2 | 179.238.3.208/32 (administrador) → EC2 | TCP 22 | SG `RadioU-web-SG`, entrada | Permitir | Solo el equipo del administrador entra por SSH a operar Docker |
| R3 | proxy → api | TCP 3000 | Red Docker `aplicacion` | Permitir | El proxy reenvía `/api/`. La API no tiene `ports:` |
| R4 | api → db | TCP 5432 | Red Docker `datos` | Permitir | Solo la API consulta la base. La db no tiene `ports:` |
| R5 | proxy → db | TCP 5432 | Redes Docker | Imposible | No comparten red: el proxy no puede ni resolver `db` |
| R6 | api → internet | Cualquiera | Red `aplicacion` con `internal: true` | Imposible | Si la API fuera comprometida, no podría sacar datos hacia afuera |
| R7 | Internet → EC2 TCP 3000, 5432 y otros | — | SG (no hay regla) + Docker (no publica) | Denegar | Dos barreras: `curl IP:3000` → timeout; `Test-NetConnection IP -Port 5432` → `False` |
| R8 | EC2 → Internet | Todo, salida | SG `RadioU-web-SG`, salida | Permitir | apt y Docker Hub (solo el proxy y el host usan la salida) |
| R9 | Oyente → CloudFront → S3 | TCP 443 HTTPS | Fuera de la VPC; política del bucket con OAC | Permitir solo a CloudFront | El audio no pasa por la VPC. El bucket bloquea el acceso público y solo CloudFront lo lee (ADR 0003). *Se crea en la siguiente fase* |

## La base de datos no tiene camino desde internet
1. El servicio `db` no tiene `ports:`, y la red `datos` es interna.
2. El grupo de seguridad no tiene regla para el 5432.
3. Ni siquiera el proxy llega a la base. Solo la API, por la red `datos`.

**Si se quitara solo una barrera:** sin la regla del SG pero con Docker sin publicar, el 5432 sigue cerrado. Con un `ports: 5432:5432` en el Compose pero sin regla en el SG, también sigue cerrado desde internet, aunque quedaría expuesto a cualquier otra máquina de la VPC. Por eso se mantienen las dos.

# ADR 0003 — Reto del proyecto: el audio se guarda en S3 y se entrega por CloudFront, no desde el servidor

- **Estado:** Aceptado
- **Fecha:** 2026-11-24

## Contexto
RadioU es el único proyecto donde **el archivo pesa**: cada episodio de podcast pesa unos 40 MB, y los oyentes están dentro y fuera del campus. El rubro que más sorprende en la factura de AWS es la **transferencia de salida a internet** (DTO), no el cómputo. Hay que decidir desde dónde se sirve el audio.

**Precios de referencia (EE. UU., us-east-1 y us-east-2 tienen la misma tarifa; consultados en diciembre de 2026):**
| Concepto | Precio |
|---|---|
| Salida a internet desde EC2 o S3 | 0,09 USD/GB. Los primeros 100 GB/mes son gratis, sumando **todos** los servicios de la cuenta |
| Salida desde CloudFront (EE. UU./Europa) | 0,085 USD/GB. **1 TB/mes gratis**, permanente, y 10 millones de peticiones gratis |
| S3 → CloudFront | Gratis |
| Almacenamiento S3 Standard | 0,023 USD por GB al mes |
| Peticiones GET a S3 | 0,0004 USD por cada 1.000 |

## Pregunta 1: ¿servidor o almacenamiento de objetos? La diferencia de costo
| Volumen mensual de audio | Desde la EC2 | S3 directo | S3 + CloudFront |
|---|---|---|---|
| 40 GB (1.000 oyentes × 40 MB) | 0 USD en capa gratuita (3,60 USD a precio de lista) | 0 USD en capa gratuita (3,60 USD a lista) | **0 USD** (3,40 USD a lista) |
| 500 GB | (500 − 100) × 0,09 = **36,00 USD** | 36,00 USD | **0 USD** |
| 1 TB (1.000 GB) | (1.000 − 100) × 0,09 = **81,00 USD** | 81,00 USD | **0 USD** |
| 2 TB | 171,00 USD | 171,00 USD | (2.000 − 1.000) × 0,085 = **85,00 USD** |

Por GB la diferencia es pequeña (0,09 frente a 0,085). La que pesa es la capa gratuita: **CloudFront regala 10 veces más (1 TB frente a 100 GB)**, y esos 100 GB de EC2/S3 se comparten con todo lo demás de la cuenta.

Servirlo desde la EC2 además cuesta en capacidad: 1.000 descargas de 40 MB consumen el ancho de banda de una t3.micro, que solo sostiene ráfagas cortas y tiene una base mucho más baja. Mientras tanto la API se pone lenta, y se rompe el RNF-01.

## Pregunta 2: 1.000 oyentes × un episodio de 40 MB, ¿cuánto cuesta el mes?
- Transferencia: 1.000 × 40 MB = **40 GB**.
- Con S3 + CloudFront:
  - Almacenamiento: 0,04 GB × 0,023 = 0,001 USD.
  - Traer el archivo de S3 al borde: gratis.
  - Entrega: 40 GB, dentro del TB gratis → 0 USD.
  - Peticiones: 1.000, dentro de los 10 millones gratis → 0 USD.
  - **Total del audio ≈ 0,00 USD/mes.** Sin capa gratuita serían 40 × 0,085 + 0,001 ≈ **3,40 USD/mes**.
- Si se sirviera desde la EC2 a precio de lista: 40 × 0,09 = **3,60 USD/mes**, más la carga en la instancia.
- A eso se suma la EC2 (ver `despliegue.md`): ≈ 1,42 USD/mes con 40 h encendida. Total ≈ **1,42 USD/mes**, dentro del RNF-06 (≤ 2 USD).

> En Colombia los oyentes se sirven desde bordes de Sudamérica, donde la tarifa de CloudFront por GB es más alta que en EE. UU. Mientras el tráfico quepa en el TB gratis no cambia nada. Si se pasa, hay que recalcularlo en la AWS Pricing Calculator.

## Decisión
- Los archivos de audio se suben a un bucket **S3 privado** (`radiou-audio`, con *Block Public Access* activado).
- Se entregan **solo por CloudFront**, con **Origin Access Control**, para que nadie descargue directamente desde S3.
- La API y la base guardan solo los metadatos: programa, título, fecha, la URL de CloudFront del episodio y las reproducciones registradas.
- Para publicar un episodio, la API entrega una **URL prefirmada de S3**. El productor sube el archivo directamente a S3, sin pasar por la EC2.

## Alternativas descartadas
- **Servir el audio desde la EC2 (Nginx o la API):** gasta la capa gratuita de 100 GB, satura la t3.micro y pierde el audio si se pierde el disco. Rompe el RNF-03 y pone en riesgo el RNF-06.
- **S3 público sin CDN:** no satura la EC2, pero cobra 0,09 USD/GB y solo regala 100 GB. Además no cachea cerca del oyente (peor TTFB, RNF-02).
- **Guardar el audio en PostgreSQL (bytea):** la base crece sin control, los respaldos se vuelven enormes y el RPO se complica.

## RNF que la justifica
- **RNF-03 (Escalabilidad):** 0 bytes de audio desde la EC2 y ≥ 90 % de aciertos de caché.
- **RNF-06 (Costo):** ≤ 2 USD/mes con 1.000 oyentes.
- **RNF-02 (TTFB):** ≤ 1 s, gracias al borde.
- **RNF-07 (Recuperación):** el audio en S3 tiene RPO 0.

## Evento que obligaría a revertirla
Si el tráfico de audio pasa de forma sostenida de unos 10 TB/mes, el costo de CloudFront sería alto y convendría evaluar un plan de tarifa plana de CloudFront o un CDN más barato. Si la universidad exigiera que el audio quedara en su propia infraestructura, se usaría un servidor propio detrás del CDN.

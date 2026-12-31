# Gestión de repuestos automotrices en PostgreSQL

**Evaluación parcial de Herramientas de Programación**  
José Alejandro Lozano Morales · 30 de diciembre de 2026

La base de datos `bd_repuestos_automotrices` organiza clientes, empleados, proveedores, categorías, productos, compras, ventas y pagos. Las compras y las ventas tienen tablas de detalle para registrar varios productos por factura. El modelo reúne 10 tablas, 69 atributos y 10 claves foráneas.

La práctica demuestra cómo registrar una compra con varios repuestos en una sola transacción. Si un detalle falla, se revierten la cabecera, los detalles anteriores y los cambios de inventario.

## Archivos del proyecto

| Archivo | Contenido |
| --- | --- |
| [01_tablas_datos.sql](01_tablas_datos.sql) | Creación de la base, tablas, restricciones, 25 registros de prueba y consultas de verificación. |
| [02_reglas_pruebas.sql](02_reglas_pruebas.sql) | Funciones, triggers, procedimiento con JSONB y pruebas de confirmación y reversión. |
| [Diagrama de pgAdmin](Diagramas/Diagrama_pgAdmin.png) | Tablas, tipos de datos, claves y relaciones del esquema público. |
| [Diagrama de DBeaver](Diagramas/Diagrama_DBeaver.png) | Vista del mismo esquema obtenida mediante ingeniería inversa. |
| [Informe de evidencias](Evidencias.pdf) | Desarrollo de la evaluación con capturas y descripciones. |
| [Capturas](Capturas/) | 69 imágenes ordenadas según la secuencia de trabajo. |

## Ejecución en pgAdmin

Las pruebas se realizaron con PostgreSQL 18 y PL/pgSQL. Se necesita una cuenta con permiso para crear bases de datos. Los scripts están preparados para una instalación nueva y generan datos de prueba.

1. Abre Query Tool en la base `postgres`. Del primer archivo, ejecuta únicamente `CREATE DATABASE bd_repuestos_automotrices;` fuera de una transacción.
2. Actualiza la lista de bases y abre Query Tool en `bd_repuestos_automotrices`. Ejecuta el resto del primer archivo desde el primer `CREATE TABLE`. Comprueba que haya cinco registros en cada tabla de clientes, empleados, proveedores, categorías y productos.
3. En la misma base, ejecuta el segundo archivo hasta antes del primer `BEGIN;`. Comprueba que las consultas muestren los dos triggers y que el inventario inicial sea cero.
4. Ejecuta el primer bloque desde `BEGIN;` hasta `COMMIT;` y luego las consultas de comprobación anteriores al siguiente `BEGIN;`.
5. Ejecuta el segundo `BEGIN;` y la llamada para `FAC-002`. **El error por cantidad negativa es intencional.** En la misma pestaña, ejecuta `ROLLBACK;` por separado y después las consultas finales.

Si ya registraste `FAC-001`, puedes repetir las consultas de verificación. Una segunda llamada con la misma factura y proveedor se rechazará por duplicación.

## Reglas de negocio

### Integridad de los datos

- Las claves primarias son UUID. Las claves foráneas impiden eliminar registros que todavía tienen filas dependientes.
- Las cédulas de clientes y empleados tienen diez dígitos y el RUC de cada proveedor tiene trece. Los salarios y los precios deben ser positivos. El inventario no puede ser negativo.
- Una factura de compra es única por proveedor. El número de factura de venta es único en toda la tabla de ventas.
- Un producto solo puede aparecer una vez por compra o venta. La cantidad y el valor unitario deben ser positivos. Cada subtotal se calcula multiplicando ambos valores.
- Cada pago corresponde a una venta y requiere un monto positivo. Se admiten efectivo, tarjeta y transferencia.

### Registro y automatización de compras

El procedimiento `proc_sgc_registrar_compra` recibe el UUID del proveedor, el UUID del empleado, el número de factura y un arreglo JSONB. Cada elemento contiene `id_producto`, `cantidad` y `costo_unitario`.

El procedimiento valida que el proveedor y el empleado estén activos, que la factura tenga un número y que el arreglo contenga al menos un detalle. Registra la cabecera como `COMPLETADA` y comprueba cada producto antes de insertar su detalle. Si encuentra un producto inactivo, inexistente o repetido, o una cantidad o costo inválidos, genera una excepción.

| Objeto | Función |
| --- | --- |
| `fn_sgc_calcular_total_compra` | Suma los subtotales de una compra y devuelve cero si no hay detalles. |
| `trg_sgc_incrementar_stock` | Llama a `fn_sgc_incrementar_stock` para sumar las unidades recibidas cuando la compra está completada. |
| `trg_sgc_actualizar_total_compra` | Llama a `fn_sgc_actualizar_total_compra` para recalcular y guardar el total de la cabecera. |

Ambos triggers se ejecutan después de insertar cada detalle de compra. Las modificaciones y eliminaciones posteriores, los cambios de estado y las ventas quedan fuera de esta automatización.

## Resultados de las pruebas

| Momento | Compras | Detalles | Unidades en inventario |
| --- | ---: | ---: | ---: |
| Antes de las pruebas | 0 | 0 | 0 |
| Después de confirmar FAC-001 | 1 | 3 | 30 |
| Después de revertir FAC-002 | 1 | 3 | 30 |

**FAC-001 · Compra confirmada.** Se registraron 10 unidades de pastillas de freno a 20,00, 15 bujías a 8,50 y 5 amortiguadores a 60,00. Los subtotales de 200,00, 127,50 y 300,00 sumaron **627,50**. El total guardado en la cabecera coincidió con el resultado de la función.

**FAC-002 · Compra revertida.** El primer detalle incluía 8 baterías y el segundo indicaba una cantidad de −5 filtros. La excepción del segundo detalle revirtió también el primero. Tras ejecutar `ROLLBACK`, la factura no figuraba en compras y el inventario de baterías seguía en cero.

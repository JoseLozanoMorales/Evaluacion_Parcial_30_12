CREATE OR REPLACE FUNCTION fn_sgc_calcular_total_compra(
    in_id_compra UUID
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    value_total NUMERIC(10,2);
BEGIN

    SELECT COALESCE(SUM(subtotal), 0)
    INTO value_total
    FROM public.sgc_tbl_detallecompra
    WHERE id_compra = in_id_compra;

    RETURN value_total;

END;
$$;

SELECT fn_sgc_calcular_total_compra(
    '30000000-0000-4000-8000-000000000001'
) AS total_compra;

CREATE OR REPLACE FUNCTION fn_sgc_incrementar_stock()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    IF EXISTS (
        SELECT 1
        FROM public.sgc_tbl_compra
        WHERE id_compra = NEW.id_compra
        AND estado = 'COMPLETADA'
    ) THEN

        UPDATE public.sgc_tbl_producto
        SET stock = stock + NEW.cantidad
        WHERE id_producto = NEW.id_producto;

    END IF;

    RETURN NEW;

END;
$$;

CREATE TRIGGER trg_sgc_incrementar_stock
AFTER INSERT
ON public.sgc_tbl_detallecompra
FOR EACH ROW
EXECUTE FUNCTION fn_sgc_incrementar_stock();

CREATE OR REPLACE FUNCTION fn_sgc_actualizar_total_compra()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    UPDATE public.sgc_tbl_compra
    SET total = fn_sgc_calcular_total_compra(
        NEW.id_compra
    )
    WHERE id_compra = NEW.id_compra;

    RETURN NEW;

END;
$$;

CREATE TRIGGER trg_sgc_actualizar_total_compra
AFTER INSERT
ON public.sgc_tbl_detallecompra
FOR EACH ROW
EXECUTE FUNCTION fn_sgc_actualizar_total_compra();

SELECT
    trigger_name AS nombre_trigger,
    event_manipulation AS evento,
    event_object_table AS tabla,
    action_timing AS momento
FROM information_schema.triggers
WHERE trigger_schema = 'public'
AND event_object_table = 'sgc_tbl_detallecompra'
ORDER BY trigger_name;

CREATE OR REPLACE PROCEDURE proc_sgc_registrar_compra(
    input_id_proveedor UUID,
    input_id_empleado UUID,
    input_numero_factura VARCHAR(30),
    input_detalle_compra JSONB
)
LANGUAGE plpgsql
AS $$
DECLARE
    value_id_compra UUID;
    value_detalle_compra JSONB;
    value_id_producto UUID;
    value_cantidad_prod INTEGER;
    value_costo_unit NUMERIC(10,2);
    value_error TEXT;
    value_codigo_error TEXT;
BEGIN

    IF NOT EXISTS(
        SELECT 1 FROM public.sgc_tbl_proveedor
        WHERE id_proveedor = input_id_proveedor
        AND estado = TRUE
    ) THEN
        RAISE EXCEPTION 'El proveedor no existe o está inactivo.';
    END IF;

    IF NOT EXISTS(
        SELECT 1 FROM public.sgc_tbl_empleado
        WHERE id_empleado = input_id_empleado
        AND estado = TRUE
    ) THEN
        RAISE EXCEPTION 'El empleado no existe o está inactivo.';
    END IF;

    IF input_numero_factura IS NULL
        OR TRIM(input_numero_factura) = '' THEN
        RAISE EXCEPTION 'El número de factura es obligatorio.';
    END IF;

    IF EXISTS(
        SELECT 1 FROM public.sgc_tbl_compra
        WHERE id_proveedor = input_id_proveedor
        AND numero_factura = TRIM(input_numero_factura)
    ) THEN
        RAISE EXCEPTION 'El número de factura ya está registrado.';
    END IF;

    IF input_detalle_compra IS NULL
        OR JSONB_TYPEOF(input_detalle_compra) <> 'array' THEN
        RAISE EXCEPTION 'El detalle debe ser un array JSON.';
    END IF;

    IF JSONB_ARRAY_LENGTH(input_detalle_compra) = 0 THEN
        RAISE EXCEPTION 'El detalle de compra está vacío.';
    END IF;

    INSERT INTO public.sgc_tbl_compra(
        fecha, total, id_proveedor, id_empleado,
        numero_factura, estado
    )
    VALUES (
        CURRENT_DATE, 0, input_id_proveedor,
        input_id_empleado, TRIM(input_numero_factura),
        'COMPLETADA'
    )
    RETURNING id_compra INTO value_id_compra;

    FOR value_detalle_compra IN
        SELECT value
        FROM JSONB_ARRAY_ELEMENTS(input_detalle_compra)
    LOOP

        IF JSONB_TYPEOF(value_detalle_compra) <> 'object' THEN
            RAISE EXCEPTION 'Cada detalle debe ser un objeto JSON.';
        END IF;

        value_id_producto :=
            (value_detalle_compra ->> 'id_producto')::UUID;

        value_cantidad_prod :=
            (value_detalle_compra ->> 'cantidad')::INTEGER;

        value_costo_unit :=
            (value_detalle_compra ->> 'costo_unitario')::NUMERIC(10,2);

        IF NOT EXISTS(
            SELECT 1 FROM public.sgc_tbl_producto
            WHERE id_producto = value_id_producto
            AND estado = TRUE
        ) THEN
            RAISE EXCEPTION
                'El producto % no existe o está inactivo.',
                value_id_producto;
        END IF;

        IF value_cantidad_prod IS NULL
            OR value_cantidad_prod <= 0 THEN
            RAISE EXCEPTION
                'Cantidad no válida para el producto %.',
                value_id_producto;
        END IF;

        IF value_costo_unit IS NULL
            OR value_costo_unit <= 0
            OR value_costo_unit = 'NaN'::NUMERIC THEN
            RAISE EXCEPTION
                'Costo no válido para el producto %.',
                value_id_producto;
        END IF;

        IF EXISTS(
            SELECT 1 FROM public.sgc_tbl_detallecompra
            WHERE id_compra = value_id_compra
            AND id_producto = value_id_producto
        ) THEN
            RAISE EXCEPTION
                'El producto % está repetido en la compra.',
                value_id_producto;
        END IF;

        INSERT INTO public.sgc_tbl_detallecompra(
            id_compra, id_producto, cantidad, costo_unitario
        )
        VALUES (
            value_id_compra, value_id_producto,
            value_cantidad_prod, value_costo_unit
        );

    END LOOP;

    RAISE NOTICE
        'La compra fue registrada correctamente. ID: %',
        value_id_compra;

EXCEPTION
    WHEN OTHERS THEN

        GET STACKED DIAGNOSTICS
            value_error = MESSAGE_TEXT,
            value_codigo_error = RETURNED_SQLSTATE;

        RAISE EXCEPTION USING
            MESSAGE = 'La compra no se registró: ' || value_error,
            ERRCODE = value_codigo_error;

END;
$$;

SELECT
    routine_name AS nombre_procedimiento,
    routine_type AS tipo,
    external_language AS lenguaje
FROM information_schema.routines
WHERE routine_schema = 'public'
AND routine_name = 'proc_sgc_registrar_compra';

SELECT
    (SELECT COUNT(*)
     FROM public.sgc_tbl_compra) AS total_compras,

    (SELECT COUNT(*)
     FROM public.sgc_tbl_detallecompra) AS total_detalles,

    (SELECT SUM(stock)
     FROM public.sgc_tbl_producto) AS stock_total;

BEGIN;

CALL proc_sgc_registrar_compra(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    '11111111-1111-4111-8111-111111111111',
    'FAC-001',
    '[
        {
            "id_producto": "20000000-0000-4000-8000-000000000001",
            "cantidad": 10,
            "costo_unitario": 20.00
        },
        {
            "id_producto": "20000000-0000-4000-8000-000000000002",
            "cantidad": 15,
            "costo_unitario": 8.50
        },
        {
            "id_producto": "20000000-0000-4000-8000-000000000003",
            "cantidad": 5,
            "costo_unitario": 60.00
        }
    ]'::JSONB
);

COMMIT;

SELECT
    c.numero_factura,
    c.fecha,
    p.razon_social AS proveedor,
    e.nombre AS empleado,
    c.total,
    c.estado
FROM public.sgc_tbl_compra c
INNER JOIN public.sgc_tbl_proveedor p
    ON c.id_proveedor = p.id_proveedor
INNER JOIN public.sgc_tbl_empleado e
    ON c.id_empleado = e.id_empleado
WHERE c.numero_factura = 'FAC-001';

SELECT
    c.numero_factura,
    p.codigo,
    p.nombre AS producto,
    d.cantidad,
    d.costo_unitario,
    d.subtotal
FROM public.sgc_tbl_detallecompra d
INNER JOIN public.sgc_tbl_compra c
    ON d.id_compra = c.id_compra
INNER JOIN public.sgc_tbl_producto p
    ON d.id_producto = p.id_producto
WHERE c.numero_factura = 'FAC-001'
ORDER BY p.codigo;

SELECT
    p.codigo,
    p.nombre,
    p.marca,
    c.nombre AS categoria,
    p.precio,
    p.stock
FROM sgc_tbl_producto p
INNER JOIN sgc_tbl_categoria c
    ON p.id_categoria = c.id_categoria
ORDER BY p.codigo;

SELECT
    numero_factura,
    total AS total_registrado,
    fn_sgc_calcular_total_compra(id_compra)
        AS total_calculado,

    CASE
        WHEN total = fn_sgc_calcular_total_compra(id_compra)
        THEN 'CORRECTO'
        ELSE 'INCORRECTO'
    END AS verificacion

FROM public.sgc_tbl_compra
WHERE numero_factura = 'FAC-001';

SELECT
    (SELECT COUNT(*)
     FROM public.sgc_tbl_compra) AS total_compras,

    (SELECT COUNT(*)
     FROM public.sgc_tbl_detallecompra) AS total_detalles,

    (SELECT SUM(stock)
     FROM public.sgc_tbl_producto) AS stock_total;

BEGIN;

CALL proc_sgc_registrar_compra(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    '11111111-1111-4111-8111-111111111111',
    'FAC-002',
    '[
        {
            "id_producto": "20000000-0000-4000-8000-000000000004",
            "cantidad": 8,
            "costo_unitario": 90.00
        },
        {
            "id_producto": "20000000-0000-4000-8000-000000000005",
            "cantidad": -5,
            "costo_unitario": 10.00
        }
    ]'::JSONB
);

ROLLBACK;

SELECT
    COUNT(*) AS compras_registradas,
    CASE
        WHEN COUNT(*) = 0
        THEN 'TRANSACCION REVERTIDA'
        ELSE 'ERROR DE TRANSACCION'
    END AS resultado
FROM public.sgc_tbl_compra
WHERE numero_factura = 'FAC-002';

SELECT
    codigo,
    nombre,
    stock
FROM public.sgc_tbl_producto
ORDER BY codigo;

SELECT
    (SELECT COUNT(*)
     FROM public.sgc_tbl_compra) AS total_compras,

    (SELECT COUNT(*)
     FROM public.sgc_tbl_detallecompra) AS total_detalles,

    (SELECT SUM(stock)
     FROM public.sgc_tbl_producto) AS stock_total;

CREATE DATABASE bd_repuestos_automotrices;

CREATE TABLE sgc_tbl_cliente(
    id_cliente UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    cedula CHAR(10) NOT NULL UNIQUE,
    nombre VARCHAR(150) NOT NULL,
    correo VARCHAR(150) NOT NULL UNIQUE,
    telefono CHAR(10),
    direccion VARCHAR(200),
    estado BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT chk_sgc_tbl_cliente_cedula
        CHECK (cedula ~ '^[0-9]{10}$'),

    CONSTRAINT chk_sgc_tbl_cliente_telefono
        CHECK (telefono ~ '^[0-9]{10}$')
);

CREATE TABLE sgc_tbl_empleado(
    id_empleado UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    cedula CHAR(10) NOT NULL UNIQUE,
    nombre VARCHAR(150) NOT NULL,
    correo VARCHAR(150) NOT NULL UNIQUE,
    cargo VARCHAR(100) NOT NULL,
    salario NUMERIC(10,2) NOT NULL,
    fecha_contrato DATE NOT NULL DEFAULT CURRENT_DATE,
    estado BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT chk_sgc_tbl_empleado_cedula
        CHECK (cedula ~ '^[0-9]{10}$'),

    CONSTRAINT chk_sgc_tbl_empleado_salario
        CHECK (salario > 0)
);

CREATE TABLE sgc_tbl_proveedor(
    id_proveedor UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ruc CHAR(13) NOT NULL UNIQUE,
    razon_social VARCHAR(150) NOT NULL,
    correo VARCHAR(150) NOT NULL UNIQUE,
    telefono CHAR(10),
    direccion VARCHAR(200),
    estado BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT chk_sgc_tbl_proveedor_ruc
        CHECK (ruc ~ '^[0-9]{13}$'),

    CONSTRAINT chk_sgc_tbl_proveedor_telefono
        CHECK (telefono ~ '^[0-9]{10}$')
);

CREATE TABLE sgc_tbl_categoria(
    id_categoria UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nombre VARCHAR(150) NOT NULL UNIQUE,
    descripcion TEXT,
    fecha_registro DATE NOT NULL DEFAULT CURRENT_DATE,
    estado BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE sgc_tbl_producto(
    id_producto UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_categoria UUID NOT NULL,
    codigo VARCHAR(20) NOT NULL UNIQUE,
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT,
    marca VARCHAR(100) NOT NULL,
    precio NUMERIC(10,2) NOT NULL,
    stock INTEGER NOT NULL DEFAULT 0,
    estado BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT fk_sgc_tbl_producto_sgc_tbl_categoria
        FOREIGN KEY (id_categoria)
        REFERENCES sgc_tbl_categoria(id_categoria)
        ON DELETE RESTRICT,

    CONSTRAINT chk_sgc_tbl_producto_precio
        CHECK (precio > 0),

    CONSTRAINT chk_sgc_tbl_producto_stock
        CHECK (stock >= 0)
);

CREATE TABLE sgc_tbl_compra(
    id_compra UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    fecha DATE NOT NULL DEFAULT CURRENT_DATE,
    total NUMERIC(10,2) NOT NULL DEFAULT 0,
    id_proveedor UUID NOT NULL,
    id_empleado UUID NOT NULL,
    numero_factura VARCHAR(30) NOT NULL,
    estado VARCHAR(15) NOT NULL DEFAULT 'PENDIENTE',

    CONSTRAINT fk_sgc_tbl_compra_sgc_tbl_proveedor
        FOREIGN KEY (id_proveedor)
        REFERENCES sgc_tbl_proveedor(id_proveedor)
        ON DELETE RESTRICT,

    CONSTRAINT fk_sgc_tbl_compra_sgc_tbl_empleado
        FOREIGN KEY (id_empleado)
        REFERENCES sgc_tbl_empleado(id_empleado)
        ON DELETE RESTRICT,

    CONSTRAINT chk_sgc_tbl_compra_total
        CHECK (total >= 0),

    CONSTRAINT uq_sgc_tbl_compra_pf
        UNIQUE (id_proveedor, numero_factura),

    CONSTRAINT chk_sgc_tbl_compra_estado
        CHECK (estado IN ('PENDIENTE','COMPLETADA','ANULADA'))
);

CREATE TABLE sgc_tbl_detallecompra(
    id_det_compra UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_compra UUID NOT NULL,
    id_producto UUID NOT NULL,
    cantidad INTEGER NOT NULL,
    costo_unitario NUMERIC(10,2) NOT NULL,
    subtotal NUMERIC(10,2) GENERATED ALWAYS AS
        (cantidad * costo_unitario) STORED,

    CONSTRAINT fk_sgc_tbl_detallecompra_sgc_tbl_compra
        FOREIGN KEY (id_compra)
        REFERENCES sgc_tbl_compra(id_compra)
        ON DELETE RESTRICT,

    CONSTRAINT fk_sgc_tbl_detallecompra_sgc_tbl_producto
        FOREIGN KEY (id_producto)
        REFERENCES sgc_tbl_producto(id_producto)
        ON DELETE RESTRICT,

    CONSTRAINT chk_sgc_tbl_detallecompra_cantidad
        CHECK (cantidad > 0),

    CONSTRAINT chk_sgc_tbl_detallecompra_costo_unitario
        CHECK (costo_unitario > 0),

    CONSTRAINT uq_sgc_tbl_detallecompra_ip
        UNIQUE (id_compra, id_producto)
);

CREATE TABLE sgc_tbl_venta(
    id_venta UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    fecha DATE NOT NULL DEFAULT CURRENT_DATE,
    total NUMERIC(10,2) NOT NULL DEFAULT 0,
    id_cliente UUID NOT NULL,
    id_empleado UUID NOT NULL,
    numero_factura VARCHAR(30) NOT NULL UNIQUE,
    estado VARCHAR(15) NOT NULL DEFAULT 'PENDIENTE',

    CONSTRAINT fk_sgc_tbl_venta_sgc_tbl_cliente
        FOREIGN KEY (id_cliente)
        REFERENCES sgc_tbl_cliente(id_cliente)
        ON DELETE RESTRICT,

    CONSTRAINT fk_sgc_tbl_venta_sgc_tbl_empleado
        FOREIGN KEY (id_empleado)
        REFERENCES sgc_tbl_empleado(id_empleado)
        ON DELETE RESTRICT,

    CONSTRAINT chk_sgc_tbl_venta_total
        CHECK (total >= 0),

    CONSTRAINT chk_sgc_tbl_venta_estado
        CHECK (estado IN ('PENDIENTE','COMPLETADA','ANULADA'))
);

CREATE TABLE sgc_tbl_detalleventa(
    id_det_venta UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_venta UUID NOT NULL,
    id_producto UUID NOT NULL,
    cantidad INTEGER NOT NULL,
    precio_unitario NUMERIC(10,2) NOT NULL,
    subtotal NUMERIC(10,2) GENERATED ALWAYS AS
        (cantidad * precio_unitario) STORED,

    CONSTRAINT fk_sgc_tbl_detalleventa_sgc_tbl_venta
        FOREIGN KEY (id_venta)
        REFERENCES sgc_tbl_venta(id_venta)
        ON DELETE RESTRICT,

    CONSTRAINT fk_sgc_tbl_detalleventa_sgc_tbl_producto
        FOREIGN KEY (id_producto)
        REFERENCES sgc_tbl_producto(id_producto)
        ON DELETE RESTRICT,

    CONSTRAINT chk_sgc_tbl_detalleventa_cantidad
        CHECK (cantidad > 0),

    CONSTRAINT chk_sgc_tbl_detalleventa_precio_unitario
        CHECK (precio_unitario > 0),

    CONSTRAINT uq_sgc_tbl_detalleventa_ip
        UNIQUE (id_venta, id_producto)
);

CREATE TABLE sgc_tbl_pago(
    id_pago UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_venta UUID NOT NULL,
    fecha DATE NOT NULL DEFAULT CURRENT_DATE,
    monto NUMERIC(10,2) NOT NULL,
    metodo_pago VARCHAR(20) NOT NULL,
    referencia VARCHAR(300) NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'CONFIRMADO',

    CONSTRAINT fk_sgc_tbl_pago_sgc_tbl_venta
        FOREIGN KEY (id_venta)
        REFERENCES sgc_tbl_venta(id_venta)
        ON DELETE RESTRICT,

    CONSTRAINT chk_sgc_tbl_pago_monto
        CHECK (monto > 0),

    CONSTRAINT chk_sgc_tbl_pago_metodo
        CHECK (metodo_pago IN ('EFECTIVO','TARJETA','TRANSFERENCIA')),

    CONSTRAINT chk_sgc_tbl_pago_estado
        CHECK (estado IN ('PENDIENTE','CONFIRMADO','ANULADO'))
);

INSERT INTO sgc_tbl_empleado
(id_empleado, cedula, nombre, correo, cargo, salario)
VALUES
('11111111-1111-4111-8111-111111111111',
'1101234567','Carlos Mendoza','carlos@example.com',
'Administrador',1200.00),

('22222222-2222-4222-8222-222222222222',
'1102345678','Andrea Torres','andrea@example.com',
'Vendedor',650.00),

('33333333-3333-4333-8333-333333333333',
'1103456789','Luis Romero','luis@example.com',
'Bodeguero',600.00),

('44444444-4444-4444-8444-444444444444',
'1104567890','Maria Castillo','maria@example.com',
'Contador',850.00),

('55555555-5555-4555-8555-555555555555',
'1105678901','Pedro Sanchez','pedro@example.com',
'Asistente',550.00);

INSERT INTO sgc_tbl_proveedor
(id_proveedor, ruc, razon_social, correo, telefono, direccion)
VALUES
('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
'1101234567001','Autorepuestos del Sur',
'ventas@autosur.example','0991234567','Loja'),

('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
'1102345678001','Importadora Automotriz',
'ventas@importadora.example','0982345678','Quito'),

('cccccccc-cccc-4ccc-8ccc-cccccccccccc',
'1103456789001','Repuestos Ecuador',
'ventas@repuestos.example','0973456789','Cuenca'),

('dddddddd-dddd-4ddd-8ddd-dddddddddddd',
'1104567890001','Distribuidora Motor',
'ventas@motor.example','0964567890','Guayaquil'),

('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',
'1105678901001','Autopartes Nacional',
'ventas@autopartes.example','0955678901','Ambato');

INSERT INTO sgc_tbl_categoria
(id_categoria, nombre, descripcion)
VALUES
('10000000-0000-4000-8000-000000000001',
'Frenos','Componentes del sistema de frenado'),

('10000000-0000-4000-8000-000000000002',
'Motor','Componentes internos y externos del motor'),

('10000000-0000-4000-8000-000000000003',
'Suspension','Componentes del sistema de suspension'),

('10000000-0000-4000-8000-000000000004',
'Sistema electrico','Componentes electricos automotrices'),

('10000000-0000-4000-8000-000000000005','Filtros','Filtros de aire,
aceite y combustible');

INSERT INTO sgc_tbl_producto
(id_producto, id_categoria, codigo, nombre, marca, precio, stock)
VALUES
('20000000-0000-4000-8000-000000000001',
'10000000-0000-4000-8000-000000000001',
'REP001','Pastillas de freno','Bosch',35.00,0),

('20000000-0000-4000-8000-000000000002',
'10000000-0000-4000-8000-000000000002',
'REP002','Bujia de encendido','NGK',12.50,0),

('20000000-0000-4000-8000-000000000003',
'10000000-0000-4000-8000-000000000003',
'REP003','Amortiguador delantero','Monroe',85.00,0),

('20000000-0000-4000-8000-000000000004',
'10000000-0000-4000-8000-000000000004',
'REP004','Bateria automotriz','Bosch',120.00,0),

('20000000-0000-4000-8000-000000000005',
'10000000-0000-4000-8000-000000000005',
'REP005','Filtro de aceite','Mann',15.00,0);

INSERT INTO sgc_tbl_cliente
(cedula, nombre, correo, telefono, direccion)
VALUES
('1106789012','Juan Perez','juan@example.com',
'0991111111','Loja'),

('1107890123','Ana Garcia','ana@example.com',
'0992222222','Quito'),

('1108901234','Diego Morales','diego@example.com',
'0993333333','Cuenca'),

('1109012345','Sofia Ramirez','sofia@example.com',
'0994444444','Ambato'),

('1100123456','David Herrera','david@example.com',
'0995555555','Guayaquil');

SELECT
    table_name AS tabla,
    COUNT(*) AS cantidad_atributos
FROM information_schema.columns
WHERE table_schema = 'public'
    AND table_name LIKE 'sgc_tbl_%'
GROUP BY table_name
ORDER BY table_name;

SELECT 'Cliente' AS tabla, COUNT(*) AS registros
FROM sgc_tbl_cliente

UNION ALL

SELECT 'Empleado', COUNT(*)
FROM sgc_tbl_empleado

UNION ALL

SELECT 'Proveedor', COUNT(*)
FROM sgc_tbl_proveedor

UNION ALL

SELECT 'Categoria', COUNT(*)
FROM sgc_tbl_categoria

UNION ALL

SELECT 'Producto', COUNT(*)
FROM sgc_tbl_producto;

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

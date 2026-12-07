-- Ejecutar solo después de importar schema.sql en una base de pruebas.
USE almacen_logistica;

DELIMITER $$
CREATE PROCEDURE assert_total_pedido(
    IN pedido INT UNSIGNED,
    IN esperado DECIMAL(12, 2),
    IN mensaje VARCHAR(128)
)
BEGIN
    IF NOT ((SELECT total_pedido FROM pedidos WHERE pedido_id = pedido) <=> esperado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = mensaje;
    END IF;
END$$
DELIMITER ;

START TRANSACTION;
INSERT INTO pedidos (cliente_id) VALUES (1);
SET @origen = LAST_INSERT_ID();
INSERT INTO pedidos (cliente_id) VALUES (1);
SET @destino = LAST_INSERT_ID();

INSERT INTO detalle_pedidos VALUES (@origen, 1, 1, 10.00);
CALL assert_total_pedido(@origen, 10.00, 'Total incorrecto tras insertar');

UPDATE detalle_pedidos
SET cantidad = 3
WHERE pedido_id = @origen AND producto_id = 1;
CALL assert_total_pedido(@origen, 30.00, 'Total incorrecto tras cambiar cantidad');

UPDATE detalle_pedidos
SET precio_unitario_historico = 12.50
WHERE pedido_id = @origen AND producto_id = 1;
CALL assert_total_pedido(@origen, 37.50, 'Total incorrecto tras cambiar precio');

INSERT INTO detalle_pedidos VALUES (@destino, 2, 1, 5.00);
UPDATE detalle_pedidos
SET pedido_id = @destino
WHERE pedido_id = @origen AND producto_id = 1;
CALL assert_total_pedido(@origen, 0.00, 'Total de origen incorrecto tras mover línea');
CALL assert_total_pedido(@destino, 42.50, 'Total de destino incorrecto tras mover línea');

DELETE FROM detalle_pedidos WHERE pedido_id = @destino AND producto_id = 1;
CALL assert_total_pedido(@destino, 5.00, 'Total incorrecto tras borrar');

ROLLBACK;
DROP PROCEDURE assert_total_pedido;

-- =====================================================================
-- Sistema de Matrícula · I.E.P. Santo Domingo de Jicamarca
-- Esquema completo + datos de prueba para todos los roles (periodo 2027)
-- MySQL 8. Uso:  sudo mysql < matricula_sdj_completo.sql
-- ATENCIÓN: borra y vuelve a crear la base matricula_sdj.
-- Las reservas se crean relativas a la hora de carga: vuelve a ejecutar
-- el script para "reiniciar" las pruebas.
-- =====================================================================

DROP DATABASE IF EXISTS matricula_sdj;
CREATE DATABASE matricula_sdj CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE matricula_sdj;
SET time_zone = '+00:00';

CREATE TABLE permiso (
  id_permiso   BIGINT AUTO_INCREMENT PRIMARY KEY,
  nombre       VARCHAR(100) NOT NULL UNIQUE,
  descripcion  VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE rol (
  id_rol       BIGINT AUTO_INCREMENT PRIMARY KEY,
  nombre       VARCHAR(50) NOT NULL UNIQUE,
  descripcion  VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE rol_permiso (
  id_rol      BIGINT NOT NULL,
  id_permiso  BIGINT NOT NULL,
  PRIMARY KEY (id_rol, id_permiso),
  CONSTRAINT fk_rp_rol FOREIGN KEY (id_rol) REFERENCES rol (id_rol),
  CONSTRAINT fk_rp_permiso FOREIGN KEY (id_permiso) REFERENCES permiso (id_permiso)
) ENGINE=InnoDB;

CREATE TABLE apoderado (
  id_apoderado  BIGINT AUTO_INCREMENT PRIMARY KEY,
  dni           VARCHAR(20)  NOT NULL UNIQUE,
  nombres       VARCHAR(100) NOT NULL,
  apellidos     VARCHAR(100) NOT NULL,
  telefono      VARCHAR(20),
  direccion     VARCHAR(200),
  correo        VARCHAR(150)
) ENGINE=InnoDB;

CREATE TABLE usuario (
  id_usuario         BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_rol             BIGINT NOT NULL,
  id_apoderado       BIGINT NULL,
  identificador_sso  VARCHAR(100) NOT NULL UNIQUE,
  nombres            VARCHAR(100) NOT NULL,
  apellidos          VARCHAR(100) NOT NULL,
  correo             VARCHAR(150),
  estado             VARCHAR(20)  NOT NULL DEFAULT 'ACTIVO',
  CONSTRAINT fk_usuario_rol FOREIGN KEY (id_rol) REFERENCES rol (id_rol),
  CONSTRAINT fk_usuario_apoderado FOREIGN KEY (id_apoderado) REFERENCES apoderado (id_apoderado)
) ENGINE=InnoDB;

CREATE TABLE grado (
  id_grado         BIGINT AUTO_INCREMENT PRIMARY KEY,
  nombre           VARCHAR(50) NOT NULL,
  nivel            VARCHAR(50) NOT NULL,
  monto_matricula  DECIMAL(10,2) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE seccion (
  id_seccion           BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_grado             BIGINT NOT NULL,
  nombre               VARCHAR(10) NOT NULL,
  aula                 VARCHAR(50),
  docente_responsable  VARCHAR(150),
  aforo_maximo         INT NOT NULL,
  estado               VARCHAR(20) NOT NULL DEFAULT 'ABIERTA',
  UNIQUE KEY uq_seccion_grado_nombre (id_grado, nombre),
  CONSTRAINT fk_seccion_grado FOREIGN KEY (id_grado) REFERENCES grado (id_grado)
) ENGINE=InnoDB;

CREATE TABLE estudiante (
  id_estudiante       BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_apoderado        BIGINT NOT NULL,
  id_grado_destino    BIGINT NULL,
  dni                 VARCHAR(20)  NOT NULL UNIQUE,
  nombres             VARCHAR(100) NOT NULL,
  apellidos           VARCHAR(100) NOT NULL,
  fecha_nacimiento    DATE,
  genero              VARCHAR(20),
  correo              VARCHAR(150),
  telefono            VARCHAR(20),
  direccion           VARCHAR(200),
  condicion           VARCHAR(20) NOT NULL DEFAULT 'REGULAR',
  excepcion_aprobada  BOOLEAN NOT NULL DEFAULT FALSE,
  CONSTRAINT fk_estudiante_apoderado FOREIGN KEY (id_apoderado) REFERENCES apoderado (id_apoderado),
  CONSTRAINT fk_estudiante_grado FOREIGN KEY (id_grado_destino) REFERENCES grado (id_grado)
) ENGINE=InnoDB;

CREATE TABLE matricula (
  id_matricula       BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_estudiante      BIGINT NOT NULL,
  id_seccion         BIGINT NOT NULL,
  periodo_academico  VARCHAR(20) NOT NULL,
  fecha_matricula    DATETIME(6) NULL,
  estado             VARCHAR(30) NOT NULL,
  fecha_reserva      DATETIME(6) NOT NULL,
  fecha_expiracion   DATETIME(6) NOT NULL,
  KEY ix_matricula_seccion (id_seccion, periodo_academico, estado),
  KEY ix_matricula_estado_exp (estado, fecha_expiracion),
  CONSTRAINT fk_matricula_estudiante FOREIGN KEY (id_estudiante) REFERENCES estudiante (id_estudiante),
  CONSTRAINT fk_matricula_seccion FOREIGN KEY (id_seccion) REFERENCES seccion (id_seccion)
) ENGINE=InnoDB;

CREATE TABLE codigo_pago (
  id_codigo_pago    BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_matricula      BIGINT NOT NULL UNIQUE,
  codigo            VARCHAR(50) NOT NULL UNIQUE,
  monto             DECIMAL(10,2) NOT NULL,
  fecha_generacion  DATETIME(6) NOT NULL,
  fecha_expiracion  DATETIME(6) NOT NULL,
  estado            VARCHAR(30) NOT NULL,
  CONSTRAINT fk_codigo_matricula FOREIGN KEY (id_matricula) REFERENCES matricula (id_matricula)
) ENGINE=InnoDB;

CREATE TABLE pago (
  id_pago                 BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_codigo_pago          BIGINT NOT NULL,
  id_usuario              BIGINT NULL,
  proveedor               VARCHAR(50)  NOT NULL,
  numero_operacion        VARCHAR(100) NOT NULL,
  monto                   DECIMAL(10,2) NOT NULL,
  fecha_pago              DATETIME(6) NOT NULL,
  metodo_pago             VARCHAR(50),
  tipo_pago               VARCHAR(20) NOT NULL,
  estado                  VARCHAR(30) NOT NULL,
  entidad_financiera      VARCHAR(100),
  referencia_comprobante  VARCHAR(150),
  ruta_comprobante        VARCHAR(300),
  nombre_comprobante      VARCHAR(200),
  fecha_registro          DATETIME(6) NOT NULL,
  UNIQUE KEY uq_pago_operacion (proveedor, numero_operacion),
  CONSTRAINT fk_pago_codigo FOREIGN KEY (id_codigo_pago) REFERENCES codigo_pago (id_codigo_pago),
  CONSTRAINT fk_pago_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario)
) ENGINE=InnoDB;

CREATE TABLE evento_pago (
  id_evento            BIGINT AUTO_INCREMENT PRIMARY KEY,
  proveedor            VARCHAR(50)  NOT NULL,
  idempotencia         VARCHAR(100) NOT NULL,
  payload              TEXT NOT NULL,
  estado               VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE',
  intentos             INT NOT NULL DEFAULT 0,
  detalle              VARCHAR(500),
  fecha_recepcion      DATETIME(6) NOT NULL,
  fecha_procesamiento  DATETIME(6) NULL,
  UNIQUE KEY uq_evento_idempotencia (proveedor, idempotencia),
  KEY ix_evento_estado (estado, intentos)
) ENGINE=InnoDB;

CREATE TABLE deuda (
  id_deuda        BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_estudiante   BIGINT NOT NULL,
  periodo         VARCHAR(20)  NOT NULL,
  concepto        VARCHAR(100) NOT NULL,
  monto           DECIMAL(10,2) NOT NULL,
  estado          VARCHAR(30) NOT NULL,
  fecha_consulta  DATETIME(6) NOT NULL,
  CONSTRAINT fk_deuda_estudiante FOREIGN KEY (id_estudiante) REFERENCES estudiante (id_estudiante)
) ENGINE=InnoDB;

CREATE TABLE validacion_minedu (
  id_validacion      BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_estudiante      BIGINT NOT NULL,
  periodo_academico  VARCHAR(20) NOT NULL,
  fecha_validacion   DATETIME(6) NOT NULL,
  resultado          VARCHAR(30) NOT NULL,
  observacion        TEXT,
  CONSTRAINT fk_minedu_estudiante FOREIGN KEY (id_estudiante) REFERENCES estudiante (id_estudiante)
) ENGINE=InnoDB;

CREATE TABLE solicitud_modificacion (
  id_solicitud            BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_estudiante           BIGINT NOT NULL,
  id_usuario_solicitante  BIGINT NOT NULL,
  id_usuario_revisor      BIGINT NULL,
  tipo_solicitud          VARCHAR(50) NOT NULL,
  motivo                  VARCHAR(50),
  descripcion             TEXT,
  datos_solicitados       TEXT,
  estado                  VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
  fecha_solicitud         DATETIME(6) NOT NULL,
  fecha_respuesta         DATETIME(6) NULL,
  observacion             TEXT,
  CONSTRAINT fk_sol_estudiante FOREIGN KEY (id_estudiante) REFERENCES estudiante (id_estudiante),
  CONSTRAINT fk_sol_solicitante FOREIGN KEY (id_usuario_solicitante) REFERENCES usuario (id_usuario),
  CONSTRAINT fk_sol_revisor FOREIGN KEY (id_usuario_revisor) REFERENCES usuario (id_usuario)
) ENGINE=InnoDB;

CREATE TABLE documento (
  id_documento    BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_solicitud    BIGINT NOT NULL,
  nombre_archivo  VARCHAR(200) NOT NULL,
  ruta_archivo    VARCHAR(300) NOT NULL,
  tipo_documento  VARCHAR(100) NOT NULL,
  fecha_subida    DATETIME(6) NOT NULL,
  CONSTRAINT fk_documento_solicitud FOREIGN KEY (id_solicitud) REFERENCES solicitud_modificacion (id_solicitud)
) ENGINE=InnoDB;

CREATE TABLE notificacion (
  id_notificacion  BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_matricula     BIGINT NULL,
  id_apoderado     BIGINT NULL,
  rol_destino      VARCHAR(50),
  tipo             VARCHAR(50) NOT NULL,
  canal            VARCHAR(20) NOT NULL,
  destinatario     VARCHAR(150),
  mensaje          TEXT NOT NULL,
  fecha_envio      DATETIME(6) NOT NULL,
  estado           VARCHAR(30) NOT NULL,
  leida            BOOLEAN NOT NULL DEFAULT FALSE,
  KEY ix_notif_apoderado (id_apoderado, fecha_envio),
  KEY ix_notif_rol (rol_destino, fecha_envio),
  CONSTRAINT fk_notif_matricula FOREIGN KEY (id_matricula) REFERENCES matricula (id_matricula),
  CONSTRAINT fk_notif_apoderado FOREIGN KEY (id_apoderado) REFERENCES apoderado (id_apoderado)
) ENGINE=InnoDB;

CREATE TABLE auditoria (
  id_auditoria  BIGINT AUTO_INCREMENT PRIMARY KEY,
  id_usuario    BIGINT NULL,
  accion        VARCHAR(100) NOT NULL,
  fecha_hora    DATETIME(6) NOT NULL,
  direccion_ip  VARCHAR(45),
  descripcion   VARCHAR(255),
  KEY ix_auditoria_fecha (fecha_hora),
  CONSTRAINT fk_auditoria_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario)
) ENGINE=InnoDB;

CREATE TABLE sesion_revocada (
  jti     VARCHAR(64) PRIMARY KEY,
  expira  DATETIME(6) NOT NULL
) ENGINE=InnoDB;

-- =====================================================================
-- Datos de referencia: permisos y roles
-- =====================================================================

INSERT INTO permiso (id_permiso, nombre, descripcion) VALUES
  (1, 'CONSULTAR_ESTUDIANTE', 'Ver estudiantes y sus matrículas'),
  (2, 'ACTUALIZAR_CONTACTO', 'Actualizar teléfono, correo y dirección del estudiante'),
  (3, 'CONSULTAR_DEUDAS', 'Consultar deudas del año anterior en CUBICOL'),
  (4, 'GENERAR_CODIGO_PAGO', 'Reservar vacante, generar código de pago y pagar en línea'),
  (5, 'CONSULTAR_SECCIONES', 'Ver secciones y vacantes'),
  (6, 'GESTIONAR_SECCIONES', 'Crear y modificar secciones'),
  (7, 'SOLICITAR_CAMBIO_DATOS', 'Registrar solicitudes de cambio de datos'),
  (8, 'SOLICITAR_EXCEPCION', 'Registrar casos excepcionales'),
  (9, 'GESTIONAR_SOLICITUDES', 'Aprobar o rechazar solicitudes de cambio de datos'),
  (10, 'GESTIONAR_EXCEPCIONES', 'Aprobar o rechazar casos excepcionales'),
  (11, 'REGISTRAR_PAGO_MANUAL', 'Registrar pagos manuales con voucher'),
  (12, 'CONSULTAR_DASHBOARD', 'Ver el panel de aforo'),
  (13, 'GENERAR_REPORTES', 'Generar y exportar reportes de matrícula'),
  (14, 'CONSULTAR_AUDITORIA', 'Consultar la bitácora de auditoría');

INSERT INTO rol (id_rol, nombre, descripcion) VALUES
  (1, 'APODERADO', 'Padre, madre o apoderado del estudiante'),
  (2, 'SUBDIRECTOR', 'Subdirección: secciones, reportes y auditoría'),
  (3, 'SECRETARIA', 'Secretaría académica: solicitudes y casos excepcionales'),
  (4, 'TESORERIA', 'Tesorería: pagos manuales y seguimiento de pagos');

INSERT INTO rol_permiso (id_rol, id_permiso) VALUES
  (1, 1),
  (1, 2),
  (1, 3),
  (1, 4),
  (1, 5),
  (1, 7),
  (1, 8),
  (2, 12),
  (2, 5),
  (2, 6),
  (2, 13),
  (2, 14),
  (2, 1),
  (3, 12),
  (3, 9),
  (3, 10),
  (3, 5),
  (3, 1),
  (3, 3),
  (4, 12),
  (4, 11),
  (4, 1),
  (4, 3);

-- =====================================================================
-- Grados y secciones del periodo 2027
-- =====================================================================
INSERT INTO grado (id_grado, nombre, nivel, monto_matricula) VALUES
  (1, '3 años', 'INICIAL', '550.00'),
  (2, '4 años', 'INICIAL', '550.00'),
  (3, '5 años', 'INICIAL', '550.00'),
  (4, '1.er grado', 'PRIMARIA', '650.00'),
  (5, '2.º grado', 'PRIMARIA', '650.00'),
  (6, '3.er grado', 'PRIMARIA', '650.00'),
  (7, '4.º grado', 'PRIMARIA', '650.00'),
  (8, '5.º grado', 'PRIMARIA', '650.00'),
  (9, '6.º grado', 'PRIMARIA', '650.00'),
  (10, '1.er año', 'SECUNDARIA', '700.00'),
  (11, '2.º año', 'SECUNDARIA', '700.00'),
  (12, '3.er año', 'SECUNDARIA', '700.00'),
  (13, '4.º año', 'SECUNDARIA', '700.00'),
  (14, '5.º año', 'SECUNDARIA', '700.00');

INSERT INTO seccion (id_seccion, id_grado, nombre, aula, docente_responsable, aforo_maximo, estado) VALUES
  (1, 1, 'A', 'Aula 101', 'Carmen Ríos', 25, 'ABIERTA'),
  (2, 2, 'A', 'Aula 102', 'Julio Paredes', 25, 'ABIERTA'),
  (3, 3, 'A', 'Aula 103', 'Elena Castro', 25, 'ABIERTA'),
  (4, 4, 'A', 'Aula 104', 'Raúl Medina', 25, 'ABIERTA'),
  (5, 5, 'A', 'Aula 105', 'Patricia Vargas', 3, 'ABIERTA'),
  (6, 6, 'A', 'Aula 106', 'Hugo Salazar', 25, 'ABIERTA'),
  (7, 7, 'A', 'Aula 107', 'Silvia Chávez', 25, 'ABIERTA'),
  (8, 8, 'A', 'Aula 108', 'Miguel Torres', 25, 'ABIERTA'),
  (9, 9, 'A', 'Aula 109', 'Silvia Chávez', 2, 'CERRADA'),
  (10, 10, 'A', 'Aula 110', 'Óscar Lazo', 25, 'ABIERTA'),
  (11, 11, 'A', 'Aula 111', 'Diana Espinoza', 25, 'ABIERTA'),
  (12, 12, 'A', 'Aula 112', 'César Rojas', 25, 'ABIERTA'),
  (13, 13, 'A', 'Aula 113', 'Teresa Huamán', 25, 'ABIERTA'),
  (14, 14, 'A', 'Aula 114', 'Luis Cárdenas', 25, 'ABIERTA'),
  (15, 4, 'B', 'Aula 115', 'Rocío Valdez', 25, 'ABIERTA'),
  (16, 5, 'B', 'Aula 116', 'Fernando Aliaga', 20, 'ABIERTA'),
  (17, 9, 'B', 'Aula 117', 'Gloria Peña', 25, 'ABIERTA'),
  (18, 12, 'B', 'Aula 118', 'Iván Soto', 30, 'ABIERTA'),
  (19, 14, 'B', 'Aula 119', 'Carmen Ríos', 25, 'CERRADA');

-- =====================================================================
-- Apoderados (los 4 primeros entran con el login de prueba de CUBICOL)
-- =====================================================================
INSERT INTO apoderado (id_apoderado, dni, nombres, apellidos, telefono, direccion, correo) VALUES
  (1, '43876532', 'Lucía', 'Mendoza Rojas', '987111001', 'Av. Los Próceres 123, Jicamarca', 'lucia.mendoza@example.com'),
  (2, '40123456', 'Carlos', 'Quispe Huamán', '987111002', 'Jr. Las Flores 456, Jicamarca', 'carlos.quispe@example.com'),
  (3, '41234567', 'Rosa', 'Flores Paredes', '987111003', 'Calle Los Olivos 789, Jicamarca', 'rosa.flores@example.com'),
  (4, '41000004', 'Pedro', 'Salas Vega', '987111004', 'Mz. B Lt. 12, Huachipa', 'pedro.salas@example.com'),
  (5, '42100001', 'Ana', 'Gómez Pérez', '987220000', 'Asoc. Santa Rosa Mz. A Lt. 3, Jicamarca', 'ana.gomez@example.com'),
  (6, '42100002', 'Jorge', 'Ramírez Soto', '987220001', 'Asoc. Santa Rosa Mz. B Lt. 4, Jicamarca', 'jorge.ramírez@example.com'),
  (7, '42100003', 'Marta', 'Díaz León', '987220002', 'Asoc. Santa Rosa Mz. C Lt. 5, Jicamarca', 'marta.díaz@example.com'),
  (8, '42100004', 'Luis', 'Torres Vela', '987220003', 'Asoc. Santa Rosa Mz. D Lt. 6, Jicamarca', 'luis.torres@example.com'),
  (9, '42100005', 'Elena', 'Castillo Ruiz', '987220004', 'Asoc. Santa Rosa Mz. E Lt. 7, Jicamarca', 'elena.castillo@example.com'),
  (10, '42100006', 'Víctor', 'Huamán Quispe', '987220005', 'Asoc. Santa Rosa Mz. F Lt. 8, Jicamarca', 'victor.huaman@example.com'),
  (11, '42100007', 'Sandra', 'Reyes Campos', '987220006', 'Asoc. Santa Rosa Mz. G Lt. 9, Jicamarca', 'sandra.reyes@example.com'),
  (12, '42100008', 'Raúl', 'Chávez Ortiz', '987220007', 'Asoc. Santa Rosa Mz. H Lt. 10, Jicamarca', 'raul.chavez@example.com'),
  (13, '42100009', 'Nancy', 'Vega Salinas', '987220008', 'Asoc. Santa Rosa Mz. I Lt. 11, Jicamarca', 'nancy.vega@example.com'),
  (14, '42100010', 'Wilmer', 'Paredes Luna', '987220009', 'Asoc. Santa Rosa Mz. J Lt. 12, Jicamarca', 'wilmer.paredes@example.com'),
  (15, '42100011', 'Karina', 'Rojas Aguilar', '987220010', 'Asoc. Santa Rosa Mz. K Lt. 13, Jicamarca', 'karina.rojas@example.com'),
  (16, '42100012', 'Henry', 'Lozano Prado', '987220011', 'Asoc. Santa Rosa Mz. L Lt. 14, Jicamarca', 'henry.lozano@example.com');

INSERT INTO usuario (id_usuario, id_rol, id_apoderado, identificador_sso, nombres, apellidos, correo) VALUES
  (1, 1, 1, 'apoderado1', 'Lucía', 'Mendoza Rojas', 'lucia.mendoza@example.com'),
  (2, 1, 2, 'apoderado2', 'Carlos', 'Quispe Huamán', 'carlos.quispe@example.com'),
  (3, 1, 3, 'apoderado3', 'Rosa', 'Flores Paredes', 'rosa.flores@example.com'),
  (4, 1, 4, 'apoderado4', 'Pedro', 'Salas Vega', 'pedro.salas@example.com'),
  (5, 2, NULL, 'subdirector', 'Ana', 'Torres Vega', 'subdireccion@example.com'),
  (6, 3, NULL, 'secretaria', 'María', 'Campos Díaz', 'secretaria@example.com'),
  (7, 4, NULL, 'tesoreria', 'Jorge', 'Ramos Cruz', 'tesoreria@example.com');

-- =====================================================================
-- Estudiantes
-- =====================================================================
INSERT INTO estudiante (id_estudiante, id_apoderado, id_grado_destino, dni, nombres, apellidos, fecha_nacimiento, genero, correo, telefono, direccion, condicion, excepcion_aprobada) VALUES
  (1, 1, 4, '78451236', 'Valentina', 'Mendoza Torres', '2020-04-12', 'F', NULL, '987111001', 'Av. Los Próceres 123, Jicamarca', 'REGULAR', 0),
  (2, 1, 7, '74125896', 'Mateo', 'Mendoza Torres', '2017-08-03', 'M', NULL, '987111001', 'Av. Los Próceres 123, Jicamarca', 'REGULAR', 0),
  (3, 2, 12, '75896321', 'Diego', 'Quispe Rojas', '2012-02-21', 'M', NULL, '987111002', 'Jr. Las Flores 456, Jicamarca', 'REGULAR', 0),
  (4, 2, 10, '76543299', 'Camila', 'Quispe Rojas', '2014-11-30', 'F', NULL, '987111002', 'Jr. Las Flores 456, Jicamarca', 'REGULAR', 0),
  (5, 2, 8, '77001122', 'Adriana', 'Quispe Rojas', '2016-06-14', 'F', NULL, '987111002', 'Jr. Las Flores 456, Jicamarca', 'REGULAR', 0),
  (6, 3, 3, '77412589', 'Sofía', 'Flores Díaz', '2021-09-09', 'F', NULL, '987111003', 'Calle Los Olivos 789, Jicamarca', 'NO_REGULAR', 0),
  (7, 3, 11, '99123456', 'Lucas', 'Flores Díaz', '2013-05-17', 'M', NULL, '987111003', 'Calle Los Olivos 789, Jicamarca', 'REGULAR', 0),
  (8, 4, 8, '78963214', 'Andrés', 'Salas Núñez', '2016-01-25', 'M', NULL, '987111004', 'Mz. B Lt. 12, Huachipa', 'REGULAR', 0),
  (9, 4, 5, '77896541', 'Gabriela', 'Salas Núñez', '2019-03-08', 'F', NULL, '987111004', 'Mz. B Lt. 12, Huachipa', 'NO_REGULAR', 0),
  (10, 4, 2, '78111222', 'Tomás', 'Salas Núñez', '2022-07-19', 'M', NULL, '987111004', 'Mz. B Lt. 12, Huachipa', 'NO_REGULAR', 1),
  (11, 5, 1, '73000000', 'Camila', 'Gómez López', '2023-01-01', 'F', NULL, '987220000', 'Asoc. Santa Rosa Mz. A Lt. 3, Jicamarca', 'REGULAR', 0),
  (12, 6, 2, '73007919', 'Sebastián', 'Ramírez García', '2022-02-02', 'M', NULL, '987220001', 'Asoc. Santa Rosa Mz. B Lt. 4, Jicamarca', 'REGULAR', 0),
  (13, 7, 2, '73015838', 'Valeria', 'Díaz Sánchez', '2022-03-03', 'F', NULL, '987220002', 'Asoc. Santa Rosa Mz. C Lt. 5, Jicamarca', 'REGULAR', 0),
  (14, 8, 3, '73023757', 'Nicolás', 'Torres Ramos', '2021-04-04', 'M', NULL, '987220003', 'Asoc. Santa Rosa Mz. D Lt. 6, Jicamarca', 'REGULAR', 0),
  (15, 9, 3, '73031676', 'Mariana', 'Castillo Cruz', '2021-05-05', 'F', NULL, '987220004', 'Asoc. Santa Rosa Mz. E Lt. 7, Jicamarca', 'REGULAR', 0),
  (16, 10, 4, '73039595', 'Gael', 'Huamán Navarro', '2020-06-06', 'M', NULL, '987220005', 'Asoc. Santa Rosa Mz. F Lt. 8, Jicamarca', 'REGULAR', 0),
  (17, 11, 4, '73047514', 'Fernanda', 'Reyes Morales', '2020-07-07', 'F', NULL, '987220006', 'Asoc. Santa Rosa Mz. G Lt. 9, Jicamarca', 'REGULAR', 0),
  (18, 12, 4, '73055433', 'Rodrigo', 'Chávez Ortega', '2020-08-08', 'M', NULL, '987220007', 'Asoc. Santa Rosa Mz. H Lt. 10, Jicamarca', 'REGULAR', 0),
  (19, 13, 5, '73063352', 'Alessandra', 'Vega Mendoza', '2019-09-09', 'F', NULL, '987220008', 'Asoc. Santa Rosa Mz. I Lt. 11, Jicamarca', 'REGULAR', 0),
  (20, 14, 5, '73071271', 'Leonardo', 'Paredes Silva', '2019-10-10', 'M', NULL, '987220009', 'Asoc. Santa Rosa Mz. J Lt. 12, Jicamarca', 'REGULAR', 0),
  (21, 15, 5, '73079190', 'Antonella', 'Rojas Herrera', '2019-11-11', 'F', NULL, '987220010', 'Asoc. Santa Rosa Mz. K Lt. 13, Jicamarca', 'REGULAR', 0),
  (22, 16, 6, '73087109', 'Fabricio', 'Lozano Ríos', '2018-12-12', 'M', NULL, '987220011', 'Asoc. Santa Rosa Mz. L Lt. 14, Jicamarca', 'REGULAR', 0),
  (23, 5, 6, '73095028', 'Nicole', 'Gómez López', '2018-01-13', 'F', NULL, '987220000', 'Asoc. Santa Rosa Mz. A Lt. 3, Jicamarca', 'REGULAR', 0),
  (24, 6, 7, '73102947', 'Bruno', 'Ramírez García', '2017-02-14', 'M', NULL, '987220001', 'Asoc. Santa Rosa Mz. B Lt. 4, Jicamarca', 'REGULAR', 0),
  (25, 7, 8, '73110866', 'Luana', 'Díaz Sánchez', '2016-03-15', 'F', NULL, '987220002', 'Asoc. Santa Rosa Mz. C Lt. 5, Jicamarca', 'REGULAR', 0),
  (26, 8, 9, '73118785', 'Iker', 'Torres Ramos', '2015-04-16', 'M', NULL, '987220003', 'Asoc. Santa Rosa Mz. D Lt. 6, Jicamarca', 'REGULAR', 0),
  (27, 9, 9, '73126704', 'Camila', 'Castillo Cruz', '2015-05-17', 'F', NULL, '987220004', 'Asoc. Santa Rosa Mz. E Lt. 7, Jicamarca', 'REGULAR', 0),
  (28, 10, 9, '73134623', 'Sebastián', 'Huamán Navarro', '2015-06-18', 'M', NULL, '987220005', 'Asoc. Santa Rosa Mz. F Lt. 8, Jicamarca', 'REGULAR', 0),
  (29, 11, 10, '73142542', 'Valeria', 'Reyes Morales', '2014-07-19', 'F', NULL, '987220006', 'Asoc. Santa Rosa Mz. G Lt. 9, Jicamarca', 'REGULAR', 0),
  (30, 12, 10, '73150461', 'Nicolás', 'Chávez Ortega', '2014-08-20', 'M', NULL, '987220007', 'Asoc. Santa Rosa Mz. H Lt. 10, Jicamarca', 'REGULAR', 0),
  (31, 13, 11, '73158380', 'Mariana', 'Vega Mendoza', '2013-09-21', 'F', NULL, '987220008', 'Asoc. Santa Rosa Mz. I Lt. 11, Jicamarca', 'REGULAR', 0),
  (32, 14, 12, '73166299', 'Gael', 'Paredes Silva', '2012-10-22', 'M', NULL, '987220009', 'Asoc. Santa Rosa Mz. J Lt. 12, Jicamarca', 'REGULAR', 0),
  (33, 15, 12, '73174218', 'Fernanda', 'Rojas Herrera', '2012-11-23', 'F', NULL, '987220010', 'Asoc. Santa Rosa Mz. K Lt. 13, Jicamarca', 'REGULAR', 0),
  (34, 16, 13, '73182137', 'Rodrigo', 'Lozano Ríos', '2011-12-24', 'M', NULL, '987220011', 'Asoc. Santa Rosa Mz. L Lt. 14, Jicamarca', 'REGULAR', 0),
  (35, 5, 13, '73190056', 'Alessandra', 'Gómez López', '2011-01-25', 'F', NULL, '987220000', 'Asoc. Santa Rosa Mz. A Lt. 3, Jicamarca', 'REGULAR', 0),
  (36, 6, 14, '73197975', 'Leonardo', 'Ramírez García', '2010-02-26', 'M', NULL, '987220001', 'Asoc. Santa Rosa Mz. B Lt. 4, Jicamarca', 'REGULAR', 0),
  (37, 7, 14, '73205894', 'Antonella', 'Díaz Sánchez', '2010-03-27', 'F', NULL, '987220002', 'Asoc. Santa Rosa Mz. C Lt. 5, Jicamarca', 'REGULAR', 0),
  (38, 8, 14, '73213813', 'Fabricio', 'Torres Ramos', '2010-04-01', 'M', NULL, '987220003', 'Asoc. Santa Rosa Mz. D Lt. 6, Jicamarca', 'REGULAR', 0),
  (39, 9, 5, '73221732', 'Nicole', 'Castillo Cruz', '2019-05-02', 'F', NULL, '987220004', 'Asoc. Santa Rosa Mz. E Lt. 7, Jicamarca', 'REGULAR', 0),
  (40, 10, 6, '73229651', 'Bruno', 'Huamán Navarro', '2018-06-03', 'M', NULL, '987220005', 'Asoc. Santa Rosa Mz. F Lt. 8, Jicamarca', 'REGULAR', 0),
  (41, 11, 13, '73237570', 'Luana', 'Reyes Morales', '2011-07-04', 'F', NULL, '987220006', 'Asoc. Santa Rosa Mz. G Lt. 9, Jicamarca', 'REGULAR', 0),
  (42, 12, 10, '73245489', 'Iker', 'Chávez Ortega', '2014-08-05', 'M', NULL, '987220007', 'Asoc. Santa Rosa Mz. H Lt. 10, Jicamarca', 'REGULAR', 0),
  (43, 13, 1, '73253408', 'Camila', 'Vega Mendoza', '2023-09-06', 'F', NULL, '987220008', 'Asoc. Santa Rosa Mz. I Lt. 11, Jicamarca', 'REGULAR', 0);

-- =====================================================================
-- Matrículas 2027, códigos de pago, pagos y eventos del banco
-- =====================================================================
INSERT INTO matricula (id_matricula, id_estudiante, id_seccion, periodo_academico, fecha_matricula, estado, fecha_reserva, fecha_expiracion) VALUES
  (1, 2, 7, '2027', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR)),
  (2, 3, 12, '2027', NULL, 'RESERVA_PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 8 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 40 HOUR)),
  (3, 5, 8, '2027', NULL, 'RESERVA_PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 18 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 30 HOUR)),
  (4, 8, 8, '2027', NULL, 'EXPIRADA', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR)),
  (5, 11, 1, '2027', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 42 HOUR)),
  (6, 12, 2, '2027', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 42 HOUR)),
  (7, 13, 2, '2027', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 42 HOUR)),
  (8, 14, 3, '2027', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR)),
  (9, 15, 3, '2027', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR)),
  (10, 16, 4, '2027', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR)),
  (11, 17, 4, '2027', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR)),
  (12, 18, 15, '2027', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR)),
  (13, 19, 5, '2027', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR)),
  (14, 20, 5, '2027', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), UTC_TIMESTAMP(6)),
  (15, 21, 16, '2027', (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 24 HOUR)),
  (16, 22, 6, '2027', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR)),
  (17, 23, 6, '2027', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR)),
  (18, 24, 7, '2027', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR)),
  (19, 25, 8, '2027', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR)),
  (20, 26, 9, '2027', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR)),
  (21, 27, 9, '2027', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR)),
  (22, 28, 17, '2027', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR)),
  (23, 29, 10, '2027', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), UTC_TIMESTAMP(6)),
  (24, 30, 10, '2027', (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 24 HOUR)),
  (25, 31, 11, '2027', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR)),
  (26, 32, 12, '2027', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR)),
  (27, 33, 18, '2027', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR)),
  (28, 34, 13, '2027', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR)),
  (29, 35, 13, '2027', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR)),
  (30, 36, 14, '2027', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR)),
  (31, 37, 14, '2027', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR)),
  (32, 38, 14, '2027', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'MATRICULADO', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), UTC_TIMESTAMP(6)),
  (33, 39, 5, '2027', NULL, 'RESERVA_PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 10 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 38 HOUR)),
  (34, 40, 6, '2027', NULL, 'RESERVA_PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 9 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 39 HOUR)),
  (35, 41, 13, '2027', NULL, 'RESERVA_PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 8 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 40 HOUR)),
  (36, 42, 10, '2027', NULL, 'EXPIRADA', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR)),
  (37, 43, 1, '2027', NULL, 'EXPIRADA', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR));

INSERT INTO codigo_pago (id_codigo_pago, id_matricula, codigo, monto, fecha_generacion, fecha_expiracion, estado) VALUES
  (1, 1, 'S2027-74125896-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), 'PAGADO'),
  (2, 2, 'S2027-75896321-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 8 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 40 HOUR), 'GENERADO'),
  (3, 3, 'S2027-77001122-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 18 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 30 HOUR), 'GENERADO'),
  (4, 4, 'S2027-78963214-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'EXPIRADO'),
  (5, 5, 'S2027-73000000-001', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 42 HOUR), 'PAGADO'),
  (6, 6, 'S2027-73007919-001', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 42 HOUR), 'PAGADO'),
  (7, 7, 'S2027-73015838-001', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 42 HOUR), 'PAGADO'),
  (8, 8, 'S2027-73023757-001', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'PAGADO'),
  (9, 9, 'S2027-73031676-001', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), 'PAGADO'),
  (10, 10, 'S2027-73039595-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'PAGADO'),
  (11, 11, 'S2027-73047514-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), 'PAGADO'),
  (12, 12, 'S2027-73055433-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), 'PAGADO'),
  (13, 13, 'S2027-73063352-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'PAGADO'),
  (14, 14, 'S2027-73071271-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), UTC_TIMESTAMP(6), 'PAGADO'),
  (15, 15, 'S2027-73079190-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 24 HOUR), 'PAGADO'),
  (16, 16, 'S2027-73087109-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'PAGADO'),
  (17, 17, 'S2027-73095028-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'PAGADO'),
  (18, 18, 'S2027-73102947-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), 'PAGADO'),
  (19, 19, 'S2027-73110866-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'PAGADO'),
  (20, 20, 'S2027-73118785-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), 'PAGADO'),
  (21, 21, 'S2027-73126704-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), 'PAGADO'),
  (22, 22, 'S2027-73134623-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'PAGADO'),
  (23, 23, 'S2027-73142542-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), UTC_TIMESTAMP(6), 'PAGADO'),
  (24, 24, 'S2027-73150461-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 24 HOUR), 'PAGADO'),
  (25, 25, 'S2027-73158380-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'PAGADO'),
  (26, 26, 'S2027-73166299-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'PAGADO'),
  (27, 27, 'S2027-73174218-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), 'PAGADO'),
  (28, 28, 'S2027-73182137-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'PAGADO'),
  (29, 29, 'S2027-73190056-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), 'PAGADO'),
  (30, 30, 'S2027-73197975-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), 'PAGADO'),
  (31, 31, 'S2027-73205894-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'PAGADO'),
  (32, 32, 'S2027-73213813-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), UTC_TIMESTAMP(6), 'PAGADO'),
  (33, 33, 'S2027-73221732-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 10 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 38 HOUR), 'GENERADO'),
  (34, 34, 'S2027-73229651-001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 9 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 39 HOUR), 'GENERADO'),
  (35, 35, 'S2027-73237570-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 8 HOUR), (UTC_TIMESTAMP(6) + INTERVAL 40 HOUR), 'GENERADO'),
  (36, 36, 'S2027-73245489-001', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'EXPIRADO'),
  (37, 37, 'S2027-73253408-001', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'EXPIRADO');

INSERT INTO pago (id_codigo_pago, id_usuario, proveedor, numero_operacion, monto, fecha_pago, metodo_pago, tipo_pago, estado, entidad_financiera, referencia_comprobante, fecha_registro) VALUES
  (1, NULL, 'demo-bank', 'OP700001', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR)),
  (5, 7, 'MANUAL', 'OP700005', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'BCP', 'MANUAL', 'CONFIRMADO', 'BCP', 'Voucher OP700005', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR)),
  (6, NULL, 'demo-bank', 'OP700006', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR)),
  (7, NULL, 'demo-bank', 'OP700007', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR)),
  (8, NULL, 'demo-bank', 'OP700008', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR)),
  (9, 7, 'MANUAL', 'OP700009', '550.00', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'BCP', 'MANUAL', 'CONFIRMADO', 'BCP', 'Voucher OP700009', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR)),
  (10, NULL, 'demo-bank', 'OP700010', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR)),
  (11, NULL, 'demo-bank', 'OP700011', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR)),
  (12, NULL, 'demo-bank', 'OP700012', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR)),
  (13, 7, 'MANUAL', 'OP700013', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'BCP', 'MANUAL', 'CONFIRMADO', 'BCP', 'Voucher OP700013', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR)),
  (14, NULL, 'demo-bank', 'OP700014', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR)),
  (15, NULL, 'demo-bank', 'OP700015', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR)),
  (16, NULL, 'demo-bank', 'OP700016', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR)),
  (17, 7, 'MANUAL', 'OP700017', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'BCP', 'MANUAL', 'CONFIRMADO', 'BCP', 'Voucher OP700017', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR)),
  (18, NULL, 'demo-bank', 'OP700018', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR)),
  (19, NULL, 'demo-bank', 'OP700019', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR)),
  (20, NULL, 'demo-bank', 'OP700020', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR)),
  (21, 7, 'MANUAL', 'OP700021', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'BCP', 'MANUAL', 'CONFIRMADO', 'BCP', 'Voucher OP700021', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR)),
  (22, NULL, 'demo-bank', 'OP700022', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR)),
  (23, NULL, 'demo-bank', 'OP700023', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR)),
  (24, NULL, 'demo-bank', 'OP700024', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR)),
  (25, 7, 'MANUAL', 'OP700025', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR), 'BCP', 'MANUAL', 'CONFIRMADO', 'BCP', 'Voucher OP700025', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR)),
  (26, NULL, 'demo-bank', 'OP700026', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR)),
  (27, NULL, 'demo-bank', 'OP700027', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR)),
  (28, NULL, 'demo-bank', 'OP700028', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR)),
  (29, 7, 'MANUAL', 'OP700029', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'BCP', 'MANUAL', 'CONFIRMADO', 'BCP', 'Voucher OP700029', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR)),
  (30, NULL, 'demo-bank', 'OP700030', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR)),
  (31, NULL, 'demo-bank', 'OP700031', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR)),
  (32, NULL, 'demo-bank', 'OP700032', '700.00', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'AGENTE', 'AUTOMATICO', 'CONFIRMADO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR)),
  (3, NULL, 'demo-bank', 'OP799001', '600.00', (UTC_TIMESTAMP(6) - INTERVAL 12 HOUR), 'APP', 'AUTOMATICO', 'RECHAZADO_MONTO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 12 HOUR)),
  (4, NULL, 'demo-bank', 'OP799002', '650.00', (UTC_TIMESTAMP(6) - INTERVAL 36 HOUR), 'AGENTE', 'AUTOMATICO', 'TARDIO', NULL, NULL, (UTC_TIMESTAMP(6) - INTERVAL 36 HOUR));

INSERT INTO evento_pago (proveedor, idempotencia, payload, estado, intentos, detalle, fecha_recepcion, fecha_procesamiento) VALUES
  ('demo-bank', 'OP700001', '{"codigoPago": "S2027-74125896-001", "numeroOperacion": "OP700001", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR)),
  ('demo-bank', 'OP700006', '{"codigoPago": "S2027-73007919-001", "numeroOperacion": "OP700006", "monto": "550.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR)),
  ('demo-bank', 'OP700007', '{"codigoPago": "S2027-73015838-001", "numeroOperacion": "OP700007", "monto": "550.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR)),
  ('demo-bank', 'OP700008', '{"codigoPago": "S2027-73023757-001", "numeroOperacion": "OP700008", "monto": "550.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR)),
  ('demo-bank', 'OP700010', '{"codigoPago": "S2027-73039595-001", "numeroOperacion": "OP700010", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR)),
  ('demo-bank', 'OP700011', '{"codigoPago": "S2027-73047514-001", "numeroOperacion": "OP700011", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR)),
  ('demo-bank', 'OP700012', '{"codigoPago": "S2027-73055433-001", "numeroOperacion": "OP700012", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR)),
  ('demo-bank', 'OP700014', '{"codigoPago": "S2027-73071271-001", "numeroOperacion": "OP700014", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR)),
  ('demo-bank', 'OP700015', '{"codigoPago": "S2027-73079190-001", "numeroOperacion": "OP700015", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR)),
  ('demo-bank', 'OP700016', '{"codigoPago": "S2027-73087109-001", "numeroOperacion": "OP700016", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR)),
  ('demo-bank', 'OP700018', '{"codigoPago": "S2027-73102947-001", "numeroOperacion": "OP700018", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR)),
  ('demo-bank', 'OP700019', '{"codigoPago": "S2027-73110866-001", "numeroOperacion": "OP700019", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR)),
  ('demo-bank', 'OP700020', '{"codigoPago": "S2027-73118785-001", "numeroOperacion": "OP700020", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR)),
  ('demo-bank', 'OP700022', '{"codigoPago": "S2027-73134623-001", "numeroOperacion": "OP700022", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR)),
  ('demo-bank', 'OP700023', '{"codigoPago": "S2027-73142542-001", "numeroOperacion": "OP700023", "monto": "700.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR)),
  ('demo-bank', 'OP700024', '{"codigoPago": "S2027-73150461-001", "numeroOperacion": "OP700024", "monto": "700.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR)),
  ('demo-bank', 'OP700026', '{"codigoPago": "S2027-73166299-001", "numeroOperacion": "OP700026", "monto": "700.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR)),
  ('demo-bank', 'OP700027', '{"codigoPago": "S2027-73174218-001", "numeroOperacion": "OP700027", "monto": "700.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR)),
  ('demo-bank', 'OP700028', '{"codigoPago": "S2027-73182137-001", "numeroOperacion": "OP700028", "monto": "700.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR)),
  ('demo-bank', 'OP700030', '{"codigoPago": "S2027-73197975-001", "numeroOperacion": "OP700030", "monto": "700.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR)),
  ('demo-bank', 'OP700031', '{"codigoPago": "S2027-73205894-001", "numeroOperacion": "OP700031", "monto": "700.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR)),
  ('demo-bank', 'OP700032', '{"codigoPago": "S2027-73213813-001", "numeroOperacion": "OP700032", "monto": "700.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR)),
  ('demo-bank', 'OP799001', '{"codigoPago": "S2027-77001122-001", "numeroOperacion": "OP799001", "monto": "600.00", "metodoPago": "APP", "estado": "PAGADO"}', 'PROCESADO', 1, 'MONTO_INCORRECTO', (UTC_TIMESTAMP(6) - INTERVAL 12 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 12 HOUR)),
  ('demo-bank', 'OP799002', '{"codigoPago": "S2027-78963214-001", "numeroOperacion": "OP799002", "monto": "650.00", "metodoPago": "AGENTE", "estado": "PAGADO"}', 'PROCESADO', 1, 'TARDIO', (UTC_TIMESTAMP(6) - INTERVAL 36 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 36 HOUR)),
  ('demo-bank', 'OP799003', '{"codigoPago": "S2027-00000000-001", "numeroOperacion": "OP799003", "monto": "650.00", "estado": "PAGADO"}', 'IGNORADO', 1, 'CODIGO_DESCONOCIDO', (UTC_TIMESTAMP(6) - INTERVAL 30 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 30 HOUR));

-- =====================================================================
-- Deudas 2026 (CUBICOL) y validaciones MINEDU
-- =====================================================================
INSERT INTO deuda (id_estudiante, periodo, concepto, monto, estado, fecha_consulta) VALUES
  (4, '2026', 'Pensión octubre 2026', '350.00', 'PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR)),
  (2, '2026', 'Pensión noviembre 2026', '350.00', 'PAGADA', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR));

INSERT INTO validacion_minedu (id_estudiante, periodo_academico, fecha_validacion, resultado, observacion) VALUES
  (2, '2027', (UTC_TIMESTAMP(6) - INTERVAL 145 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (3, '2027', (UTC_TIMESTAMP(6) - INTERVAL 241 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (5, '2027', (UTC_TIMESTAMP(6) - INTERVAL 241 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (8, '2027', (UTC_TIMESTAMP(6) - INTERVAL 97 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (11, '2027', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (12, '2027', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (13, '2027', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (14, '2027', (UTC_TIMESTAMP(6) - INTERVAL 121 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (15, '2027', (UTC_TIMESTAMP(6) - INTERVAL 145 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (16, '2027', (UTC_TIMESTAMP(6) - INTERVAL 169 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (17, '2027', (UTC_TIMESTAMP(6) - INTERVAL 193 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (18, '2027', (UTC_TIMESTAMP(6) - INTERVAL 217 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (19, '2027', (UTC_TIMESTAMP(6) - INTERVAL 241 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (20, '2027', (UTC_TIMESTAMP(6) - INTERVAL 49 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (21, '2027', (UTC_TIMESTAMP(6) - INTERVAL 73 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (22, '2027', (UTC_TIMESTAMP(6) - INTERVAL 97 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (23, '2027', (UTC_TIMESTAMP(6) - INTERVAL 121 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (24, '2027', (UTC_TIMESTAMP(6) - INTERVAL 145 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (25, '2027', (UTC_TIMESTAMP(6) - INTERVAL 169 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (26, '2027', (UTC_TIMESTAMP(6) - INTERVAL 193 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (27, '2027', (UTC_TIMESTAMP(6) - INTERVAL 217 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (28, '2027', (UTC_TIMESTAMP(6) - INTERVAL 241 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (29, '2027', (UTC_TIMESTAMP(6) - INTERVAL 49 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (30, '2027', (UTC_TIMESTAMP(6) - INTERVAL 73 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (31, '2027', (UTC_TIMESTAMP(6) - INTERVAL 97 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (32, '2027', (UTC_TIMESTAMP(6) - INTERVAL 121 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (33, '2027', (UTC_TIMESTAMP(6) - INTERVAL 145 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (34, '2027', (UTC_TIMESTAMP(6) - INTERVAL 169 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (35, '2027', (UTC_TIMESTAMP(6) - INTERVAL 193 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (36, '2027', (UTC_TIMESTAMP(6) - INTERVAL 217 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (37, '2027', (UTC_TIMESTAMP(6) - INTERVAL 241 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (38, '2027', (UTC_TIMESTAMP(6) - INTERVAL 49 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (39, '2027', (UTC_TIMESTAMP(6) - INTERVAL 241 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (40, '2027', (UTC_TIMESTAMP(6) - INTERVAL 241 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (41, '2027', (UTC_TIMESTAMP(6) - INTERVAL 241 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (42, '2027', (UTC_TIMESTAMP(6) - INTERVAL 97 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (43, '2027', (UTC_TIMESTAMP(6) - INTERVAL 121 HOUR), 'VALIDO', 'Datos conformes con el registro oficial.'),
  (7, '2027', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'OBSERVADO', 'Los datos del estudiante no coinciden con el registro oficial (SIAGIE).');

-- =====================================================================
-- Solicitudes de cambio de datos y casos excepcionales
-- =====================================================================
INSERT INTO solicitud_modificacion (id_estudiante, id_usuario_solicitante, id_usuario_revisor, tipo_solicitud, motivo, descripcion, datos_solicitados, estado, fecha_solicitud, fecha_respuesta, observacion) VALUES
  (7, 3, NULL, 'CAMBIO_DATOS', NULL, 'El DNI de Lucas se registró mal y por eso MINEDU observa sus datos. El correcto es 71234567 (adjunto copia).', '{"dni": "71234567"}', 'PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 50 HOUR), NULL, NULL),
  (9, 4, NULL, 'CASO_EXCEPCIONAL', 'TRASLADO', 'Gabriela viene trasladada de otro colegio de Chosica en medio del proceso. Solicito evaluar su matrícula.', NULL, 'PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 26 HOUR), NULL, NULL),
  (1, 1, NULL, 'CAMBIO_DATOS', NULL, 'Su segundo nombre no aparece en el sistema.', '{"nombres": "Valentina Sofía"}', 'PENDIENTE', (UTC_TIMESTAMP(6) - INTERVAL 5 HOUR), NULL, NULL),
  (10, 4, 6, 'CASO_EXCEPCIONAL', 'REINCORPORACION_SALUD', 'Tomás no pudo asistir el año pasado por un tratamiento médico.', NULL, 'APROBADA', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'Se adjuntó el informe médico. Se aprueba la reincorporación.'),
  (2, 1, 6, 'CAMBIO_DATOS', NULL, 'Corregir la fecha de nacimiento.', '{"fechaNacimiento": "2017-08-03"}', 'APROBADA', (UTC_TIMESTAMP(6) - INTERVAL 360 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 336 HOUR), 'Corregido según el DNI.'),
  (3, 2, 6, 'CAMBIO_DATOS', NULL, 'Cambiar el DNI del estudiante.', '{"dni": "75896000"}', 'RECHAZADA', (UTC_TIMESTAMP(6) - INTERVAL 288 HOUR), (UTC_TIMESTAMP(6) - INTERVAL 264 HOUR), 'El DNI adjunto no corresponde al estudiante. Vuelve a enviar la solicitud con el documento correcto.');

INSERT INTO notificacion (id_matricula, id_apoderado, rol_destino, tipo, canal, destinatario, mensaje, fecha_envio, estado, leida) VALUES
  (1, 1, NULL, 'RESERVA_GENERADA', 'EMAIL', 'lucia.mendoza@example.com', 'Reservamos la vacante de Mateo Mendoza Torres en 4.º grado sección A. Paga con el código S2027-74125896-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), 'ENVIADA', 1),
  (1, 1, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'lucia.mendoza@example.com', '¡Matrícula confirmada! Mateo Mendoza Torres quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'ENVIADA', 0),
  (2, 2, NULL, 'RESERVA_GENERADA', 'EMAIL', 'carlos.quispe@example.com', 'Reservamos la vacante de Diego Quispe Rojas en 3.er año sección A. Paga con el código S2027-75896321-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 8 HOUR), 'ENVIADA', 0),
  (3, 2, NULL, 'RESERVA_GENERADA', 'EMAIL', 'carlos.quispe@example.com', 'Reservamos la vacante de Adriana Quispe Rojas en 5.º grado sección A. Paga con el código S2027-77001122-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 18 HOUR), 'ENVIADA', 0),
  (4, 4, NULL, 'RESERVA_GENERADA', 'EMAIL', 'pedro.salas@example.com', 'Reservamos la vacante de Andrés Salas Núñez en 5.º grado sección A. Paga con el código S2027-78963214-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), 'ENVIADA', 1),
  (4, 4, NULL, 'RESERVA_EXPIRADA', 'EMAIL', 'pedro.salas@example.com', 'La reserva de Andrés Salas Núñez venció sin pago y la vacante se liberó. Puedes elegir una sección otra vez.', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'ENVIADA', 0),
  (5, 5, NULL, 'RESERVA_GENERADA', 'EMAIL', 'ana.gomez@example.com', 'Reservamos la vacante de Camila Gómez López en 3 años sección A. Paga con el código S2027-73000000-001 el monto exacto S/ 550.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), 'ENVIADA', 1),
  (5, 5, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'ana.gomez@example.com', '¡Matrícula confirmada! Camila Gómez López quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'ENVIADA', 0),
  (6, 6, NULL, 'RESERVA_GENERADA', 'EMAIL', 'jorge.ramírez@example.com', 'Reservamos la vacante de Sebastián Ramírez García en 4 años sección A. Paga con el código S2027-73007919-001 el monto exacto S/ 550.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), 'ENVIADA', 1),
  (6, 6, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'jorge.ramírez@example.com', '¡Matrícula confirmada! Sebastián Ramírez García quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'ENVIADA', 0),
  (7, 7, NULL, 'RESERVA_GENERADA', 'EMAIL', 'marta.díaz@example.com', 'Reservamos la vacante de Valeria Díaz Sánchez en 4 años sección A. Paga con el código S2027-73015838-001 el monto exacto S/ 550.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 6 HOUR), 'ENVIADA', 1),
  (7, 7, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'marta.díaz@example.com', '¡Matrícula confirmada! Valeria Díaz Sánchez quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'ENVIADA', 0),
  (8, 8, NULL, 'RESERVA_GENERADA', 'EMAIL', 'luis.torres@example.com', 'Reservamos la vacante de Nicolás Torres Ramos en 5 años sección A. Paga con el código S2027-73023757-001 el monto exacto S/ 550.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'ENVIADA', 1),
  (8, 8, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'luis.torres@example.com', '¡Matrícula confirmada! Nicolás Torres Ramos quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'ENVIADA', 0),
  (9, 9, NULL, 'RESERVA_GENERADA', 'EMAIL', 'elena.castillo@example.com', 'Reservamos la vacante de Mariana Castillo Cruz en 5 años sección A. Paga con el código S2027-73031676-001 el monto exacto S/ 550.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), 'ENVIADA', 1),
  (9, 9, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'elena.castillo@example.com', '¡Matrícula confirmada! Mariana Castillo Cruz quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'ENVIADA', 0),
  (10, 10, NULL, 'RESERVA_GENERADA', 'EMAIL', 'victor.huaman@example.com', 'Reservamos la vacante de Gael Huamán Navarro en 1.er grado sección A. Paga con el código S2027-73039595-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), 'ENVIADA', 1),
  (10, 10, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'victor.huaman@example.com', '¡Matrícula confirmada! Gael Huamán Navarro quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'ENVIADA', 0),
  (11, 11, NULL, 'RESERVA_GENERADA', 'EMAIL', 'sandra.reyes@example.com', 'Reservamos la vacante de Fernanda Reyes Morales en 1.er grado sección A. Paga con el código S2027-73047514-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'ENVIADA', 1),
  (11, 11, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'sandra.reyes@example.com', '¡Matrícula confirmada! Fernanda Reyes Morales quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'ENVIADA', 0),
  (12, 12, NULL, 'RESERVA_GENERADA', 'EMAIL', 'raul.chavez@example.com', 'Reservamos la vacante de Rodrigo Chávez Ortega en 1.er grado sección B. Paga con el código S2027-73055433-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), 'ENVIADA', 1),
  (12, 12, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'raul.chavez@example.com', '¡Matrícula confirmada! Rodrigo Chávez Ortega quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'ENVIADA', 0),
  (13, 13, NULL, 'RESERVA_GENERADA', 'EMAIL', 'nancy.vega@example.com', 'Reservamos la vacante de Alessandra Vega Mendoza en 2.º grado sección A. Paga con el código S2027-73063352-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), 'ENVIADA', 1),
  (13, 13, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'nancy.vega@example.com', '¡Matrícula confirmada! Alessandra Vega Mendoza quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'ENVIADA', 0),
  (14, 14, NULL, 'RESERVA_GENERADA', 'EMAIL', 'wilmer.paredes@example.com', 'Reservamos la vacante de Leonardo Paredes Silva en 2.º grado sección A. Paga con el código S2027-73071271-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'ENVIADA', 1),
  (14, 14, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'wilmer.paredes@example.com', '¡Matrícula confirmada! Leonardo Paredes Silva quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'ENVIADA', 0),
  (15, 15, NULL, 'RESERVA_GENERADA', 'EMAIL', 'karina.rojas@example.com', 'Reservamos la vacante de Antonella Rojas Herrera en 2.º grado sección B. Paga con el código S2027-73079190-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'ENVIADA', 1),
  (15, 15, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'karina.rojas@example.com', '¡Matrícula confirmada! Antonella Rojas Herrera quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR), 'ENVIADA', 0),
  (16, 16, NULL, 'RESERVA_GENERADA', 'EMAIL', 'henry.lozano@example.com', 'Reservamos la vacante de Fabricio Lozano Ríos en 3.er grado sección A. Paga con el código S2027-73087109-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), 'ENVIADA', 1),
  (16, 16, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'henry.lozano@example.com', '¡Matrícula confirmada! Fabricio Lozano Ríos quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR), 'ENVIADA', 0),
  (17, 5, NULL, 'RESERVA_GENERADA', 'EMAIL', 'ana.gomez@example.com', 'Reservamos la vacante de Nicole Gómez López en 3.er grado sección A. Paga con el código S2027-73095028-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'ENVIADA', 1),
  (17, 5, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'ana.gomez@example.com', '¡Matrícula confirmada! Nicole Gómez López quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'ENVIADA', 0),
  (18, 6, NULL, 'RESERVA_GENERADA', 'EMAIL', 'jorge.ramírez@example.com', 'Reservamos la vacante de Bruno Ramírez García en 4.º grado sección A. Paga con el código S2027-73102947-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), 'ENVIADA', 1),
  (18, 6, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'jorge.ramírez@example.com', '¡Matrícula confirmada! Bruno Ramírez García quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'ENVIADA', 0),
  (19, 7, NULL, 'RESERVA_GENERADA', 'EMAIL', 'marta.díaz@example.com', 'Reservamos la vacante de Luana Díaz Sánchez en 5.º grado sección A. Paga con el código S2027-73110866-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), 'ENVIADA', 1),
  (19, 7, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'marta.díaz@example.com', '¡Matrícula confirmada! Luana Díaz Sánchez quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'ENVIADA', 0),
  (20, 8, NULL, 'RESERVA_GENERADA', 'EMAIL', 'luis.torres@example.com', 'Reservamos la vacante de Iker Torres Ramos en 6.º grado sección A. Paga con el código S2027-73118785-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'ENVIADA', 1),
  (20, 8, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'luis.torres@example.com', '¡Matrícula confirmada! Iker Torres Ramos quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'ENVIADA', 0),
  (21, 9, NULL, 'RESERVA_GENERADA', 'EMAIL', 'elena.castillo@example.com', 'Reservamos la vacante de Camila Castillo Cruz en 6.º grado sección A. Paga con el código S2027-73126704-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), 'ENVIADA', 1),
  (21, 9, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'elena.castillo@example.com', '¡Matrícula confirmada! Camila Castillo Cruz quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'ENVIADA', 0),
  (22, 10, NULL, 'RESERVA_GENERADA', 'EMAIL', 'victor.huaman@example.com', 'Reservamos la vacante de Sebastián Huamán Navarro en 6.º grado sección B. Paga con el código S2027-73134623-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), 'ENVIADA', 1),
  (22, 10, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'victor.huaman@example.com', '¡Matrícula confirmada! Sebastián Huamán Navarro quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'ENVIADA', 0),
  (23, 11, NULL, 'RESERVA_GENERADA', 'EMAIL', 'sandra.reyes@example.com', 'Reservamos la vacante de Valeria Reyes Morales en 1.er año sección A. Paga con el código S2027-73142542-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'ENVIADA', 1),
  (23, 11, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'sandra.reyes@example.com', '¡Matrícula confirmada! Valeria Reyes Morales quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'ENVIADA', 0),
  (24, 12, NULL, 'RESERVA_GENERADA', 'EMAIL', 'raul.chavez@example.com', 'Reservamos la vacante de Nicolás Chávez Ortega en 1.er año sección A. Paga con el código S2027-73150461-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'ENVIADA', 1),
  (24, 12, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'raul.chavez@example.com', '¡Matrícula confirmada! Nicolás Chávez Ortega quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 67 HOUR), 'ENVIADA', 0),
  (25, 13, NULL, 'RESERVA_GENERADA', 'EMAIL', 'nancy.vega@example.com', 'Reservamos la vacante de Mariana Vega Mendoza en 2.º año sección A. Paga con el código S2027-73158380-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), 'ENVIADA', 1),
  (25, 13, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'nancy.vega@example.com', '¡Matrícula confirmada! Mariana Vega Mendoza quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR), 'ENVIADA', 0),
  (26, 14, NULL, 'RESERVA_GENERADA', 'EMAIL', 'wilmer.paredes@example.com', 'Reservamos la vacante de Gael Paredes Silva en 3.er año sección A. Paga con el código S2027-73166299-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'ENVIADA', 1),
  (26, 14, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'wilmer.paredes@example.com', '¡Matrícula confirmada! Gael Paredes Silva quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'ENVIADA', 0),
  (27, 15, NULL, 'RESERVA_GENERADA', 'EMAIL', 'karina.rojas@example.com', 'Reservamos la vacante de Fernanda Rojas Herrera en 3.er año sección B. Paga con el código S2027-73174218-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), 'ENVIADA', 1),
  (27, 15, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'karina.rojas@example.com', '¡Matrícula confirmada! Fernanda Rojas Herrera quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'ENVIADA', 0),
  (28, 16, NULL, 'RESERVA_GENERADA', 'EMAIL', 'henry.lozano@example.com', 'Reservamos la vacante de Rodrigo Lozano Ríos en 4.º año sección A. Paga con el código S2027-73182137-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 168 HOUR), 'ENVIADA', 1),
  (28, 16, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'henry.lozano@example.com', '¡Matrícula confirmada! Rodrigo Lozano Ríos quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 163 HOUR), 'ENVIADA', 0),
  (29, 5, NULL, 'RESERVA_GENERADA', 'EMAIL', 'ana.gomez@example.com', 'Reservamos la vacante de Alessandra Gómez López en 4.º año sección A. Paga con el código S2027-73190056-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'ENVIADA', 1),
  (29, 5, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'ana.gomez@example.com', '¡Matrícula confirmada! Alessandra Gómez López quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'ENVIADA', 0),
  (30, 6, NULL, 'RESERVA_GENERADA', 'EMAIL', 'jorge.ramírez@example.com', 'Reservamos la vacante de Leonardo Ramírez García en 5.º año sección A. Paga con el código S2027-73197975-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 216 HOUR), 'ENVIADA', 1),
  (30, 6, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'jorge.ramírez@example.com', '¡Matrícula confirmada! Leonardo Ramírez García quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'ENVIADA', 0),
  (31, 7, NULL, 'RESERVA_GENERADA', 'EMAIL', 'marta.díaz@example.com', 'Reservamos la vacante de Antonella Díaz Sánchez en 5.º año sección A. Paga con el código S2027-73205894-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 240 HOUR), 'ENVIADA', 1),
  (31, 7, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'marta.díaz@example.com', '¡Matrícula confirmada! Antonella Díaz Sánchez quedó matriculada para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'ENVIADA', 0),
  (32, 8, NULL, 'RESERVA_GENERADA', 'EMAIL', 'luis.torres@example.com', 'Reservamos la vacante de Fabricio Torres Ramos en 5.º año sección A. Paga con el código S2027-73213813-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'ENVIADA', 1),
  (32, 8, NULL, 'MATRICULA_CONFIRMADA', 'EMAIL', 'luis.torres@example.com', '¡Matrícula confirmada! Fabricio Torres Ramos quedó matriculado para el año 2027. Ya puedes descargar la constancia en PDF.', (UTC_TIMESTAMP(6) - INTERVAL 43 HOUR), 'ENVIADA', 0),
  (33, 9, NULL, 'RESERVA_GENERADA', 'EMAIL', 'elena.castillo@example.com', 'Reservamos la vacante de Nicole Castillo Cruz en 2.º grado sección A. Paga con el código S2027-73221732-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 10 HOUR), 'ENVIADA', 0),
  (34, 10, NULL, 'RESERVA_GENERADA', 'EMAIL', 'victor.huaman@example.com', 'Reservamos la vacante de Bruno Huamán Navarro en 3.er grado sección A. Paga con el código S2027-73229651-001 el monto exacto S/ 650.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 9 HOUR), 'ENVIADA', 0),
  (35, 11, NULL, 'RESERVA_GENERADA', 'EMAIL', 'sandra.reyes@example.com', 'Reservamos la vacante de Luana Reyes Morales en 4.º año sección A. Paga con el código S2027-73237570-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 8 HOUR), 'ENVIADA', 0),
  (36, 12, NULL, 'RESERVA_GENERADA', 'EMAIL', 'raul.chavez@example.com', 'Reservamos la vacante de Iker Chávez Ortega en 1.er año sección A. Paga con el código S2027-73245489-001 el monto exacto S/ 700.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 96 HOUR), 'ENVIADA', 1),
  (36, 12, NULL, 'RESERVA_EXPIRADA', 'EMAIL', 'raul.chavez@example.com', 'La reserva de Iker Chávez Ortega venció sin pago y la vacante se liberó. Puedes elegir una sección otra vez.', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'ENVIADA', 0),
  (37, 13, NULL, 'RESERVA_GENERADA', 'EMAIL', 'nancy.vega@example.com', 'Reservamos la vacante de Camila Vega Mendoza en 3 años sección A. Paga con el código S2027-73253408-001 el monto exacto S/ 550.00 dentro de las 48 horas.', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'ENVIADA', 1),
  (37, 13, NULL, 'RESERVA_EXPIRADA', 'EMAIL', 'nancy.vega@example.com', 'La reserva de Camila Vega Mendoza venció sin pago y la vacante se liberó. Puedes elegir una sección otra vez.', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'ENVIADA', 0),
  (3, NULL, 'TESORERIA', 'PAGO_MONTO_INCORRECTO', 'INTERNA', NULL, 'Pago op. OP799001 por S/ 600.00 no coincide con el monto exigido S/ 650.00 (código S2027-77001122-001).', (UTC_TIMESTAMP(6) - INTERVAL 12 HOUR), 'ENVIADA', 0),
  (3, NULL, 'SECRETARIA', 'PAGO_MONTO_INCORRECTO', 'INTERNA', NULL, 'Pago op. OP799001 por S/ 600.00 no coincide con el monto exigido S/ 650.00 (código S2027-77001122-001).', (UTC_TIMESTAMP(6) - INTERVAL 12 HOUR), 'ENVIADA', 0),
  (4, NULL, 'TESORERIA', 'PAGO_TARDIO', 'INTERNA', NULL, 'Pago op. OP799002 recibido después de vencida la reserva (código S2027-78963214-001). Reubicar al estudiante o gestionar la devolución.', (UTC_TIMESTAMP(6) - INTERVAL 36 HOUR), 'ENVIADA', 0),
  (4, NULL, 'SECRETARIA', 'PAGO_TARDIO', 'INTERNA', NULL, 'Pago op. OP799002 recibido después de vencida la reserva (código S2027-78963214-001). Reubicar al estudiante o gestionar la devolución.', (UTC_TIMESTAMP(6) - INTERVAL 36 HOUR), 'ENVIADA', 0),
  (NULL, NULL, 'SECRETARIA', 'SOLICITUD_NUEVA', 'INTERNA', NULL, 'Nueva solicitud de cambio de datos de Lucas Flores Díaz.', (UTC_TIMESTAMP(6) - INTERVAL 50 HOUR), 'ENVIADA', 0),
  (NULL, NULL, 'SECRETARIA', 'CASO_EXCEPCIONAL_NUEVO', 'INTERNA', NULL, 'Nuevo caso excepcional (traslado) de Gabriela Salas Núñez.', (UTC_TIMESTAMP(6) - INTERVAL 26 HOUR), 'ENVIADA', 0),
  (NULL, 4, NULL, 'CASO_EXCEPCIONAL_APROBADO', 'EMAIL', 'pedro.salas@example.com', 'Secretaría aprobó el caso excepcional de Tomás Salas Núñez. Ya puedes continuar con su matrícula.', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'ENVIADA', 0),
  (NULL, 2, NULL, 'SOLICITUD_RECHAZADA', 'EMAIL', 'carlos.quispe@example.com', 'Tu solicitud de cambio de datos de Diego Quispe Rojas fue rechazada: el DNI adjunto no corresponde.', (UTC_TIMESTAMP(6) - INTERVAL 264 HOUR), 'ENVIADA', 1);

-- =====================================================================
-- Bitácora de auditoría (muestra)
-- =====================================================================
INSERT INTO auditoria (id_usuario, accion, fecha_hora, descripcion) VALUES
  (7, 'PAGO_MANUAL_CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 1 HOUR), 'Matrícula 5 confirmada con op. OP700005 (MANUAL)'),
  (7, 'PAGO_MANUAL_CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 139 HOUR), 'Matrícula 9 confirmada con op. OP700009 (MANUAL)'),
  (7, 'PAGO_MANUAL_CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 235 HOUR), 'Matrícula 13 confirmada con op. OP700013 (MANUAL)'),
  (7, 'PAGO_MANUAL_CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 115 HOUR), 'Matrícula 17 confirmada con op. OP700017 (MANUAL)'),
  (7, 'PAGO_MANUAL_CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 211 HOUR), 'Matrícula 21 confirmada con op. OP700021 (MANUAL)'),
  (7, 'PAGO_MANUAL_CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 91 HOUR), 'Matrícula 25 confirmada con op. OP700025 (MANUAL)'),
  (7, 'PAGO_MANUAL_CONFIRMADO', (UTC_TIMESTAMP(6) - INTERVAL 187 HOUR), 'Matrícula 29 confirmada con op. OP700029 (MANUAL)'),
  (5, 'INICIO_SESION', (UTC_TIMESTAMP(6) - INTERVAL 72 HOUR), 'Inicio de sesión SSO (SUBDIRECTOR)'),
  (5, 'SECCION_CREADA', (UTC_TIMESTAMP(6) - INTERVAL 480 HOUR), 'Sección 3.er año B creada (aforo 30)'),
  (5, 'SECCION_MODIFICADA', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'Sección 5.º año B cerrada manualmente'),
  (NULL, 'CIERRE_AUTOMATICO_SECCION', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'Sección 6.º grado A cerrada: 2 de 2 vacantes con matrícula confirmada'),
  (6, 'INICIO_SESION', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'Inicio de sesión SSO (SECRETARIA)'),
  (6, 'CASO_EXCEPCIONAL_APROBADO', (UTC_TIMESTAMP(6) - INTERVAL 192 HOUR), 'Caso excepcional de Tomás Salas Núñez aprobado'),
  (6, 'SOLICITUD_RECHAZADA', (UTC_TIMESTAMP(6) - INTERVAL 264 HOUR), 'Solicitud de cambio de datos de Diego Quispe Rojas rechazada'),
  (7, 'INICIO_SESION', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), 'Inicio de sesión SSO (TESORERIA)'),
  (1, 'INICIO_SESION', (UTC_TIMESTAMP(6) - INTERVAL 144 HOUR), 'Inicio de sesión SSO (APODERADO)'),
  (1, 'DESCARGA_CONSTANCIA', (UTC_TIMESTAMP(6) - INTERVAL 120 HOUR), 'Constancia de la matrícula 1'),
  (NULL, 'RESERVAS_EXPIRADAS', (UTC_TIMESTAMP(6) - INTERVAL 48 HOUR), '2 reserva(s) liberada(s) por vencimiento de 48 h');

-- Resumen rápido
SELECT m.estado, COUNT(*) AS cantidad FROM matricula m GROUP BY m.estado;

/*
   ASIGNATURA: CONSULTA DE BASE DE DATOS
   EXPERIENCIA 3 - SEMANA 8
   ACTIVIDAD: APLICANDO CONTROL DE ACCESO A BASES DE DATOS
   AUTOR: CARLOS RODRIGUEZ
*/

-- ==========================================================
-- CREACION DESDE SYSTEM DE LOS USUARIOS 1 Y 2
-- CASO 1 PARTE 1.1: USUARIO DUEÑO (PRY2205_USER1)
-- ==========================================================

-- 1. Crear el Usuario PRY2205_USER1
CREATE USER PRY2205_USER1 
    IDENTIFIED BY "Sumativa8"  -- Contraseña
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS; 
    
-- 2. Crear el Rol para el usuario dueño según Tabla 3 de instrucciones
CREATE ROLE PRY2205_ROL_D;


-- 3. Asignar privilegios al Rol
-- Permisos básicos de conexión y uso de espacio
GRANT CREATE SESSION TO PRY2205_ROL_D;
-- Permisos específicos solicitados: Crear Vistas y Sinónimos (Públicos y Privados)
GRANT CREATE TABLE TO PRY2205_ROL_D;
GRANT CREATE INDEXTYPE TO PRY2205_ROL_D;
GRANT CREATE VIEW TO PRY2205_ROL_D;
GRANT CREATE SYNONYM TO PRY2205_ROL_D;
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;
-- Permiso para eliminar sinónimos públicos
GRANT DROP PUBLIC SYNONYM TO PRY2205_ROL_D;


-- 4. Asignar el Rol al Usuario
GRANT PRY2205_ROL_D TO PRY2205_USER1;
ALTER USER PRY2205_USER1 DEFAULT ROLE PRY2205_ROL_D;

-- ==========================================================
-- CASO 1: PARTE 1.2: USUARIO DESARROLLADOR (PRY2205_USER2)
-- ==========================================================

-- 1. CREACIÓN DE USUARIO
-- Se crea el usuario PRY2205_USER2 con su tablespace y cuotas.
CREATE USER PRY2205_USER2 
    IDENTIFIED BY "Sumativa_8" 
    DEFAULT TABLESPACE USERS  
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS;

-- 2. CREACIÓN DE ROLES
-- Se crea el Rol de Programador (ROL_P) según Tabla 3 de instrucciones.
CREATE ROLE PRY2205_ROL_P;

-- 3. ASIGNACIÓN DE PRIVILEGIOS AL ROL
-- Privilegios de Sistema base
GRANT CONNECT TO PRY2205_ROL_P;

-- Privilegios solicitados en la Tabla 2:
-- "Crear secuencias, crear disparadores (triggers), crear tablas"
GRANT CREATE TABLE TO PRY2205_ROL_P;
GRANT CREATE SEQUENCE TO PRY2205_ROL_P;
GRANT CREATE TRIGGER TO PRY2205_ROL_P;
-- Permiso explícito para crear Vistas (A veces necesario para reportes intermedios como en el caso 3.1)
GRANT CREATE VIEW TO PRY2205_ROL_P;

-- 4. ASIGNACIÓN DEL ROL AL USUARIO

GRANT PRY2205_ROL_P TO PRY2205_USER2;
ALTER USER PRY2205_USER2 DEFAULT ROLE PRY2205_ROL_P;


-- ==========================================================
-- Aplicando estrategias de uso de nombre alternativos para los objetos.
-- ==========================================================

-- 1. CREACIÓN DE SINÓNIMOS PÚBLICOS

CREATE OR REPLACE PUBLIC SYNONYM PUB_AUTOR       FOR PRY2205_USER1.AUTOR;
CREATE OR REPLACE PUBLIC SYNONYM PUB_CARRERA     FOR PRY2205_USER1.CARRERA;
CREATE OR REPLACE PUBLIC SYNONYM PUB_EDITORIAL   FOR PRY2205_USER1.EDITORIAL;
CREATE OR REPLACE PUBLIC SYNONYM PUB_EJEMPLAR    FOR PRY2205_USER1.EJEMPLAR;
CREATE OR REPLACE PUBLIC SYNONYM PUB_EMPLEADO    FOR PRY2205_USER1.EMPLEADO;
CREATE OR REPLACE PUBLIC SYNONYM PUB_ESCUELA     FOR PRY2205_USER1.ESCUELA;
CREATE OR REPLACE PUBLIC SYNONYM PUB_ALUMNO      FOR PRY2205_USER1.ALUMNO;
CREATE OR REPLACE PUBLIC SYNONYM PUB_PRESTAMO    FOR PRY2205_USER1.PRESTAMO;
CREATE OR REPLACE PUBLIC SYNONYM PUB_LIBRO       FOR PRY2205_USER1.LIBRO;
-- Tablas de reglas de negocio necesarias para los cálculos de multas
CREATE OR REPLACE PUBLIC SYNONYM PUB_MULTA_REF   FOR PRY2205_USER1.VALOR_MULTA_PRESTAMO;
CREATE OR REPLACE PUBLIC SYNONYM PUB_REBAJA      FOR PRY2205_USER1.REBAJA_MULTA;


-- 2. CREACIÓN DE SINÓNIMOS PRIVADOS
CREATE OR REPLACE SYNONYM PRIV_AUTOR     FOR AUTOR;
CREATE OR REPLACE SYNONYM PRIV_LIBRO     FOR LIBRO;
CREATE OR REPLACE SYNONYM PRIV_PRESTAMO  FOR PRESTAMO;
CREATE OR REPLACE SYNONYM PRIV_ALUMNO    FOR ALUMNO;


-- 3. ASIGNACIÓN DE ACCESO A DATOS AL ROL DE PROGRAMADOR (ROL_P)

GRANT SELECT ON AUTOR TO PRY2205_ROL_P;
GRANT SELECT ON CARRERA TO PRY2205_ROL_P;
GRANT SELECT ON EDITORIAL TO PRY2205_ROL_P;
GRANT SELECT ON EJEMPLAR TO PRY2205_ROL_P;
GRANT SELECT ON EMPLEADO TO PRY2205_ROL_P;
GRANT SELECT ON ESCUELA TO PRY2205_ROL_P;
GRANT SELECT ON ALUMNO TO PRY2205_ROL_P;
GRANT SELECT ON PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON VALOR_MULTA_PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON REBAJA_MULTA TO PRY2205_ROL_P;

-- Confirmar cambios
COMMIT;


-- ==========================================================
-- CASO 2: CREACIÓN DE INFORME DE STOCK (TABLA Y SECUENCIA)
-- ==========================================================

-- 1. CREACIÓN DE SECUENCIA

CREATE SEQUENCE SEQ_CONTROL_STOCK
    START WITH 1
    INCREMENT BY 1
    NOCACHE;

-- 2. CREACIÓN DE TABLA DE INFORME 

CREATE TABLE CONTROL_STOCK_LIBROS AS
SELECT 
    0 AS ID_CONTROL, -- Placeholder temporal
    L.LIBROID AS LIBRO_ID,
    L.NOMBRE_LIBRO,
    
    -- 1. Cantidad total de ejemplares
    -- Corrección: Usamos E.LIBROID en lugar de E.LIBRO_LIBROID
    (SELECT COUNT(*) 
     FROM PUB_EJEMPLAR E 
     WHERE E.LIBROID = L.LIBROID) AS TOTAL_EJEMPLARES,
    
    -- 2. En préstamo (Hace 2 años, filtrado por empleados)
    -- Corrección: Usamos P.EMPLEADOID en lugar de P.EMPLEADO_EMPLEADOID
    (SELECT COUNT(*)
     FROM PUB_PRESTAMO P
     WHERE P.LIBROID = L.LIBROID
       AND EXTRACT(YEAR FROM P.FECHA_INICIO) = EXTRACT(YEAR FROM SYSDATE) - 2
       AND P.EMPLEADOID IN (190, 180, 150)
    ) AS EN_PRESTAMO,
    
    -- 3. Disponibles (Total - Prestados)
    ((SELECT COUNT(*) FROM PUB_EJEMPLAR E WHERE E.LIBROID = L.LIBROID) -
     (SELECT COUNT(*)
      FROM PUB_PRESTAMO P
      WHERE P.LIBROID = L.LIBROID
        AND EXTRACT(YEAR FROM P.FECHA_INICIO) = EXTRACT(YEAR FROM SYSDATE) - 2
        AND P.EMPLEADOID IN (190, 180, 150)
     )) AS DISPONIBLES,
     
    -- 4. Porcentaje Préstamo
    ROUND(
        (SELECT COUNT(*)
         FROM PUB_PRESTAMO P
         WHERE P.LIBROID = L.LIBROID
           AND EXTRACT(YEAR FROM P.FECHA_INICIO) = EXTRACT(YEAR FROM SYSDATE) - 2
           AND P.EMPLEADOID IN (190, 180, 150)
        ) / NULLIF((SELECT COUNT(*) FROM PUB_EJEMPLAR E WHERE E.LIBROID = L.LIBROID), 0) * 100
    , 2) AS PORCENTAJE_PRESTAMO,
    
    -- 5. Stock Crítico
    CASE 
        WHEN ((SELECT COUNT(*) FROM PUB_EJEMPLAR E WHERE E.LIBROID = L.LIBROID) -
              (SELECT COUNT(*)
               FROM PUB_PRESTAMO P
               WHERE P.LIBROID = L.LIBROID
                 AND EXTRACT(YEAR FROM P.FECHA_INICIO) = EXTRACT(YEAR FROM SYSDATE) - 2
                 AND P.EMPLEADOID IN (190, 180, 150)
              )) > 2 THEN 'S'
        ELSE 'N'
    END AS STOCK_CRITICO

FROM PUB_LIBRO L
WHERE EXISTS (
    SELECT 1 
    FROM PUB_PRESTAMO P 
    WHERE P.LIBROID = L.LIBROID
      AND EXTRACT(YEAR FROM P.FECHA_INICIO) = EXTRACT(YEAR FROM SYSDATE) - 2
      AND P.EMPLEADOID IN (190, 180, 150)
)
ORDER BY L.LIBROID;

-- 3. POBLAR EL ID CON LA SECUENCIA

UPDATE CONTROL_STOCK_LIBROS 
SET ID_CONTROL = SEQ_CONTROL_STOCK.NEXTVAL;

-- 4. CONFIRMAR CAMBIOS
COMMIT;

-- ==========================================================
-- CASO 3.1: CREACIÓN DE VISTA DE MULTAS
-- ==========================================================

-- 1. CREAR SINÓNIMOS PRIVADOS
-- La instrucción exige usar sinónimos. Creamos los que faltan para 
-- las tablas que usaremos en la vista (Carrera y Rebajas).
CREATE OR REPLACE SYNONYM PRIV_CARRERA      FOR CARRERA;
CREATE OR REPLACE SYNONYM PRIV_REBAJA_MULTA FOR REBAJA_MULTA;


-- 2. CREACIÓN DE LA VISTA VW_DETALLE_MULTAS
-- Objetivo: Calcular multas del 3% diario para préstamos de hace 2 años
-- con rebajas según convenio de carrera.

CREATE OR REPLACE VIEW VW_DETALLE_MULTAS AS
SELECT 
    P.PRESTAMOID AS ID_PRESTAMO,
    -- Concatenación de nombre: Nombre + Apellido Paterno
    INITCAP(A.NOMBRE || ' ' || A.APATERNO) AS NOMBRE_ALUMNO,
    C.DESCRIPCION AS NOMBRE_CARRERA,
    L.LIBROID AS ID_LIBRO,
    
    -- Formato de moneda: $999.999
    TO_CHAR(L.PRECIO, '$999G999') AS VALOR_LIBRO,
    
    P.FECHA_TERMINO,
    P.FECHA_ENTREGA,
    
    -- Cálculo de días de atraso (Resta de fechas)
    (P.FECHA_ENTREGA - P.FECHA_TERMINO) AS DIAS_ATRASO,
    
    -- Cálculo Valor Multa: Precio * 3% * Días de atraso
    TO_CHAR(
        ROUND(L.PRECIO * 0.03 * (P.FECHA_ENTREGA - P.FECHA_TERMINO), 0), 
        '$999G999'
    ) AS VALOR_MULTA,
    
    -- Porcentaje de rebaja: Traemos el valor (ej: 6) y dividimos por 100 (0.06). 
    -- Si es nulo (sin convenio), es 0.
    NVL(R.PORC_REBAJA_MULTA, 0) / 100 AS PORCENTAJE_REBAJA_MULTA,
    
    -- Valor Rebajado: Multa - (Multa * % Descuento)
    TO_CHAR(
        ROUND(
            (L.PRECIO * 0.03 * (P.FECHA_ENTREGA - P.FECHA_TERMINO)) - 
            ((L.PRECIO * 0.03 * (P.FECHA_ENTREGA - P.FECHA_TERMINO)) * (NVL(R.PORC_REBAJA_MULTA, 0) / 100)), 
            0
        ), 
        '$999G999'
    ) AS VALOR_REBAJADO

FROM PRIV_PRESTAMO P
    JOIN PRIV_ALUMNO A  ON P.ALUMNOID = A.ALUMNOID
    JOIN PRIV_CARRERA C ON A.CARRERAID = C.CARRERAID
    JOIN PRIV_LIBRO L   ON P.LIBROID = L.LIBROID
    -- Left Join porque no todas las carreras tienen rebaja (convenio)
    LEFT JOIN PRIV_REBAJA_MULTA R ON C.CARRERAID = R.CARRERAID

WHERE 
    -- Condición 1: Préstamos terminados hace 2 años (paramétrico)
    EXTRACT(YEAR FROM P.FECHA_TERMINO) = EXTRACT(YEAR FROM SYSDATE) - 2
    -- Condición 2: Entregados con atraso (Fecha entrega mayor a término)
    AND P.FECHA_ENTREGA > P.FECHA_TERMINO

ORDER BY P.FECHA_ENTREGA DESC;

-- Confirmar creación
COMMIT;

-- ==========================================================
-- CASO 3.2: CREACIÓN DE ÍNDICES PARA OPTIMIZACION
-- ==========================================================

/* JUSTIFICACIÓN:
   1. Las tablas ALUMNO, LIBRO, CARRERA y REBAJA_MULTA ya tienen índices 
      únicos porque tienen PRIMARY KEYS definidas en el script inicial.
      No es necesario volver a indexarlas.
      
   2. La tabla PRESTAMO provoca el costo alto (FULL SCAN) porque:
      - Filtra por fechas (WHERE) sin índice.
      - Hace JOIN por claves foráneas (FK) que no están indexadas.
*/

-- 1. ÍNDICE COMPUESTO PARA FILTRADO DE FECHAS
CREATE INDEX IDX_PRESTAMO_FECHAS 
ON PRIV_PRESTAMO(FECHA_TERMINO, FECHA_ENTREGA);

-- 2. ÍNDICE PARA JOIN CON ALUMNOS
CREATE INDEX IDX_PRESTAMO_ALUMNO 
ON PRIV_PRESTAMO(ALUMNOID);

-- 3. ÍNDICE PARA JOIN CON LIBROS
CREATE INDEX IDX_PRESTAMO_LIBRO 
ON PRIV_PRESTAMO(LIBROID);

-- Confirmar cambios
COMMIT;


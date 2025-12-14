------------- Actividad Sumativa 3: Caso DBMS COLLEGE -------------------


-- CASO 1: ESTRATEGIA DE SEGURIDAD (todas se realizan en la sesion SYSTEM).
-- Paso 1: Creación de usuarios de base de datos
---------------------------------------------------
CREATE USER PRY2205_USER1
IDENTIFIED BY User1_202500
DEFAULT TABLESPACE users
TEMPORARY TABLESPACE temp
QUOTA UNLIMITED ON users;

CREATE USER PRY2205_USER2
IDENTIFIED BY User2_202500
DEFAULT TABLESPACE users
TEMPORARY TABLESPACE temp;
-- Aumentar la cuota de almacenamiento  a 300 MB, espacio permitido en el tablespace.
ALTER USER PRY2205_USER2 QUOTA 250M ON DATA;

-- Paso 2: Privilegios básicos de conexión
------------------------------------------------------
GRANT CREATE SESSION TO PRY2205_USER1;
GRANT CREATE SESSION TO PRY2205_USER2;

-- Paso 3: Creacion del Rol del dueño del modelo y Rol de consultas para el Desarrollador
--------------------------------------------------------------------------------------------
CREATE ROLE PRY2205_ROL_D;

GRANT CREATE TABLE TO PRY2205_ROL_D;
GRANT CREATE VIEW TO PRY2205_ROL_D;
GRANT CREATE SYNONYM TO PRY2205_ROL_D;
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;

CREATE ROLE PRY2205_ROL_P;

-- Paso 4: Asignación de roles a usuarios
------------------------------------------------------
GRANT PRY2205_ROL_D TO PRY2205_USER1;
GRANT PRY2205_ROL_P TO PRY2205_USER2;


/* Paso 5: Se crea una conexion nueva como PRY2205_USER1
----------------------------------------------------------
Donde se realizaran las siguientes acciones:
- Ejecutar Script completo con creacion y poblamiento de tablas.
- Creacion de los sinonimos publicos y privados necearios para el ejercicio.
- Otorgar permisos de SELECT al PRY2205_ROL_P.
*/

-- 5.1: Creacion de Sinónimos públicos para tablas principales
-------------------------------------------------------------------
CREATE PUBLIC SYNONYM ALUMNO      FOR PRY2205_USER1.ALUMNO;
CREATE PUBLIC SYNONYM PRESTAMO    FOR PRY2205_USER1.PRESTAMO;
CREATE PUBLIC SYNONYM LIBRO       FOR PRY2205_USER1.LIBRO;
CREATE PUBLIC SYNONYM EJEMPLAR    FOR PRY2205_USER1.EJEMPLAR;
CREATE PUBLIC SYNONYM CARRERA     FOR PRY2205_USER1.CARRERA;
CREATE PUBLIC SYNONYM AUTOR       FOR PRY2205_USER1.AUTOR;
CREATE PUBLIC SYNONYM EDITORIAL   FOR PRY2205_USER1.EDITORIAL;
CREATE PUBLIC SYNONYM EMPLEADO    FOR PRY2205_USER1.EMPLEADO;
CREATE PUBLIC SYNONYM ESCUELA     FOR PRY2205_USER1.ESCUELA;

CREATE PUBLIC SYNONYM VALOR_MULTA_PRESTAMO 
FOR PRY2205_USER1.VALOR_MULTA_PRESTAMO;

CREATE PUBLIC SYNONYM REBAJA_MULTA 
FOR PRY2205_USER1.REBAJA_MULTA;

CREATE PUBLIC SYNONYM DETALLE_PRESTAMO_MENSUAL 
FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;

CREATE PUBLIC SYNONYM RESUMEN_PRESTAMO_MENSUAL 
FOR PRY2205_USER1.RESUMEN_PRESTAMO_MENSUAL;

-- 5.2: Otorgamiento de permisos al rol PRY2205_ROL_P
---------------------------------------------------------
-- Permisos de solo consulta para el Desarrollador

GRANT SELECT ON ALUMNO TO PRY2205_ROL_P;
GRANT SELECT ON PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON EJEMPLAR TO PRY2205_ROL_P;
GRANT SELECT ON CARRERA TO PRY2205_ROL_P;
GRANT SELECT ON VALOR_MULTA_PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON REBAJA_MULTA TO PRY2205_ROL_P;


/* Paso 6: Se crea una conexion nueva como PRY2205_USER2
----------------------------------------------------------
Donde se realizaran las siguientes acciones:
-- Prueba de Consultas SELECT solo mediante sinónimos.
Por ejemplo: para verificacion de las funcionalidades.
*/

SELECT a.nombre, a.apaterno, l.nombre_libro
FROM ALUMNO a
JOIN PRESTAMO p ON a.alumnoid = p.alumnoid
JOIN LIBRO l ON p.libroid = l.libroid;


--**********************************************************************--

-- CASO 2: CREACION DE INFORMES
-- Usuario que ejecuta la accion: PRY2205_USER2
------------------------------------------------------

-- Paso 1: Desde la conexion SYSTEM Grant privilegios para la creacion de Secuencias.
GRANT CREATE SEQUENCE TO PRY2205_USER2;

-- Paso 2: Desde la conexion SYSTEM Grant privilegios para la creacion de tablas y de roles.
/* Dichos privilegios se conceden a PRY2205_USER2 debido a que para la realizcion del Informe es necesario
la creacion de una nueva tabla a traves de Consulta SELECT y para la insercion de datos a través de un INSERT */
GRANT CREATE TABLE TO PRY2205_USER2;
GRANT PRY2205_ROL_P TO PRY2205_USER2;

-- Paso 3: Conectado como PRY2205_USER1.
GRANT SELECT ON LIBRO    TO PRY2205_ROL_P;
GRANT SELECT ON EJEMPLAR TO PRY2205_ROL_P;
GRANT SELECT ON PRESTAMO TO PRY2205_ROL_P;

-- Paso 4: Conectado como User PRY2205_USER2 dara paso a la Creacion de Tabla CONTROL_STOCK_LIBROS.

-- Paso 4.1: Creacion de secuencia SEQ_CONTROL_STOCK.
CREATE SEQUENCE SEQ_CONTROL_STOCK
START WITH 1
INCREMENT BY 1
NOCACHE;
 
CREATE TABLE CONTROL_STOCK_LIBROS (
   id_control            NUMBER,
   id_libro              NUMBER,
   nombre_libro          VARCHAR2(70),
   total_ejemplares      NUMBER,
   en_prestamo           NUMBER,
   disponibles            NUMBER,
   porcentaje_prestamo   NUMBER(5,2),
   stock_critico         CHAR(1)
);

-- Paso 5: Creacion de sentencia INSERT INTO la tabla previamente creada.

INSERT INTO CONTROL_STOCK_LIBROS
SELECT
   SEQ_CONTROL_STOCK.NEXTVAL AS ID_CONTROL,
   t.id_libro,
   t.nombre_libro,
   t.total_ejemplares,
   t.en_prestamo,
   t.disponibles,
   t.porcentaje_prestamo,
   t.stock_critico
FROM (
   SELECT
      l.libroid AS ID_LIBRO,
      l.nombre_libro AS NOMBRE_LIBRO,
      COUNT(e.ejemplarid) AS TOTAL_EJEMPLARES,

      SUM(CASE
            WHEN p.prestamoid IS NOT NULL THEN 1
            ELSE 0
          END) AS EN_PRESTAMO,

      COUNT(e.ejemplarid)
      - SUM(CASE
              WHEN p.prestamoid IS NOT NULL THEN 1
              ELSE 0
            END) AS DISPONIBLES,

      ROUND(
         (SUM(CASE
                 WHEN p.prestamoid IS NOT NULL THEN 1
                 ELSE 0
               END) / COUNT(e.ejemplarid)) * 100,
         2
      ) AS PORCENTAJE_PRESTAMO,

      CASE
         WHEN (COUNT(e.ejemplarid)
               - SUM(CASE WHEN p.prestamoid IS NOT NULL THEN 1 ELSE 0 END)) > 2
         THEN 'S'
         ELSE 'N'
      END AS STOCK_CRITICO

   FROM LIBRO l
   INNER JOIN EJEMPLAR e
     ON l.libroid = e.libroid
   LEFT JOIN PRESTAMO p
     ON p.libroid = e.libroid
    AND p.ejemplarid = e.ejemplarid
    AND p.empleadoid IN (150,180,190)
    AND EXTRACT(YEAR FROM p.fecha_inicio) = EXTRACT(YEAR FROM SYSDATE) - 2
   GROUP BY l.libroid, l.nombre_libro
) t;

COMMIT; -- Necesario para evitar paralelismo dentro de Oracle.

-- Paso 5: Visibilidad completa del Informe Control Stock Bibliográfico.
SELECT *
FROM CONTROL_STOCK_LIBROS
ORDER BY id_libro;

--**********************************************************************--

-- CASO 3: Optimización de sentencias SQL

-- Paso 1: Conectado como usuario PRY2205_USER1 crear la Vista VW_DETALLE_MULTAS.
-- Importante destacar que todas las acciones del caso 3 se realizan como PRY2205_USER1.

CREATE OR REPLACE VIEW VW_DETALLE_MULTAS AS
SELECT
   p.prestamoid AS ID_PRESTAMO,
   a.nombre || ' ' || a.apaterno AS NOMBRE_ALUMNO,
   c.descripcion AS NOMBRE_CARRERA,
   l.libroid AS ID_LIBRO,
   TO_CHAR(l.precio, '$999G999G999',
           'NLS_NUMERIC_CHARACTERS='',.''') AS VALOR_LIBRO,
   p.fecha_termino AS FECHA_TERMINO,
   p.fecha_entrega AS FECHA_ENTREGA,
   (p.fecha_entrega - p.fecha_termino) AS DIAS_ATRASO,
   TO_CHAR(
      ROUND(
         l.precio * 0.03 *
         (p.fecha_entrega - p.fecha_termino),
         0
      ),
      '$999G999G999',
      'NLS_NUMERIC_CHARACTERS='',.'''
   ) AS VALOR_MULTA,
   NVL(rm.porc_rebaja_multa, 0) AS PORCENTAJE_REBAJA_MULTA,
   TO_CHAR(
      ROUND(
         (l.precio * 0.03 *
          (p.fecha_entrega - p.fecha_termino))
         -
         (l.precio * 0.03 *
          (p.fecha_entrega - p.fecha_termino)
          * NVL(rm.porc_rebaja_multa,0) / 100),
         0
      ),
      '$999G999G999',
      'NLS_NUMERIC_CHARACTERS='',.'''
   ) AS VALOR_REBAJADO
FROM PRESTAMO p
INNER JOIN ALUMNO a
   ON p.alumnoid = a.alumnoid
INNER JOIN CARRERA c
   ON a.carreraid = c.carreraid
INNER JOIN LIBRO l
   ON p.libroid = l.libroid
LEFT JOIN REBAJA_MULTA rm
   ON c.carreraid = rm.carreraid
WHERE p.fecha_entrega > p.fecha_termino
  AND p.fecha_termino >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -24)
  AND p.fecha_termino <  ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
ORDER BY p.fecha_entrega DESC;

-- Paso 2: Visibilizacion de Informe de Multas por Préstamos Atrasados.
SELECT * FROM VW_DETALLE_MULTAS;

-- Paso 3: Optimizacion de consultas.
-- Plan de Ejecucion ANTES de la optimizacion.
EXPLAIN PLAN FOR
SELECT *
FROM VW_DETALLE_MULTAS;

SELECT * 
FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Paso 3.1: Creacion de indices para optimizacion.

-- Indice para filtro de optimizacion en PRESTAMO.
CREATE INDEX IDX_PRESTAMO_FT_AL_LB
ON PRESTAMO (fecha_termino, alumnoid, libroid);

-- Indice para Joins en ALUMNO.
CREATE INDEX IDX_ALUMNO_CARRERA
ON ALUMNO (alumnoid, carreraid);

-- Indice en LIBRO para optimizar join y el usa de calculos en precio.
CREATE INDEX IDX_LIBRO_LIBROID_PRECIO
ON LIBRO (libroid, precio);

-- Paso 3.2: Actualizacion de estadisticas para que ORACLE tome los indices en consideracion.
-- En la sesion de System, otorgar los permisos al user PRY2205_USER1 para actualizar estadisticas.
GRANT EXECUTE ON DBMS_STATS TO PRY2205_USER1;

BEGIN
   DBMS_STATS.GATHER_TABLE_STATS(
      ownname => 'PRY2205_USER1',
      tabname => 'PRESTAMO',
      cascade => TRUE
   );
   DBMS_STATS.GATHER_TABLE_STATS(
      ownname => 'PRY2205_USER1',
      tabname => 'ALUMNO',
      cascade => TRUE
   );
   DBMS_STATS.GATHER_TABLE_STATS(
      ownname => 'PRY2205_USER1',
      tabname => 'LIBRO',
      cascade => TRUE
   );
END;
/

-- Plan de Ejecucion DESPUES de la optimizacion
EXPLAIN PLAN FOR
SELECT *
FROM VW_DETALLE_MULTAS;

SELECT * 
FROM TABLE(DBMS_XPLAN.DISPLAY);

/* Se observa claramente la utilizacion del IDX_LIBRO_LIBROID_PRECIO dentro del nuevo plan de ejecucion,
bajando de manera global dentro del el costo de 11 a 10, 10 a 9 y 2 a 1 (en varias sesiones del plan) lo que evidencia 
una mejora en el acceso a los datos. Por su parte se estima que los otros dos indices no son usados por el Oracle debido 
al reducido tamaño de las tablas, siendo mas eficiente en costo el Full scan para esas columnas/filas. */


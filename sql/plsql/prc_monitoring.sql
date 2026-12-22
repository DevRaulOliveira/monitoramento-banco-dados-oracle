CREATE OR REPLACE PROCEDURE PRC_MONITORING (
    p_session_id     IN VARCHAR2,
    p_retention_days IN NUMBER DEFAULT 180
) AS
    v_count_col  NUMBER;
    v_sql        VARCHAR2(4000);
    v_max_dt     TIMESTAMP;
    v_rows       NUMBER;
    v_date_chk   VARCHAR2(10);
    v_hour_chk   VARCHAR2(10);
    v_result     VARCHAR2(15);
BEGIN
    FOR r IN (
        SELECT *
        FROM   PARAMETER
        WHERE  ACTIVE_FLAG = 'Y'
    ) LOOP
        -- 1. Valida existência da coluna de controle no dicionário do Oracle 19c
        SELECT COUNT(*)
        INTO   v_count_col
        FROM   ALL_TAB_COLUMNS
        WHERE  OWNER       = UPPER(r.SCHEMA_NAME)
        AND    TABLE_NAME  = UPPER(r.OBJECT_NAME)
        AND    COLUMN_NAME = UPPER(r.DATE_COLUMN);

        IF v_count_col = 0 THEN
            INSERT INTO MONITORING (
                NU_SESSION, DT_LAST_UPDATE, SCHEMA_NAME, OBJECT_NAME,
                FREQUENCY_TYPE, ACTUAL_DATE, ESTIMATED_TIME,
                UP_DATE_CHECK, UP_HOUR_CHECK, RESULT_UPDATE, ERROR_MESSAGE
            ) VALUES (
                p_session_id, NULL, r.SCHEMA_NAME, r.OBJECT_NAME,
                r.FREQUENCY_TYPE, TRUNC(SYSDATE), r.UPDATE_TIME,
                'SKIPPED', 'NA', 'WARNING',
                'Coluna obrigatória não encontrada: ' || r.DATE_COLUMN
            );
            CONTINUE;
        END IF;

        -- 2. SQL dinâmico com identificadores validados via DBMS_ASSERT
        v_sql := 'SELECT MAX(' || DBMS_ASSERT.SIMPLE_SQL_NAME(r.DATE_COLUMN) || '), COUNT(*) ' ||
                 'FROM ' || DBMS_ASSERT.ENQUOTE_NAME(UPPER(r.SCHEMA_NAME), FALSE) || '.' ||
                            DBMS_ASSERT.ENQUOTE_NAME(UPPER(r.OBJECT_NAME), FALSE);

        BEGIN
            EXECUTE IMMEDIATE v_sql INTO v_max_dt, v_rows;

            -- 3. Regras de data e horário (ajuste conforme fuso/janela de negócio)
            v_date_chk := CASE
                WHEN v_max_dt IS NULL THEN 'MISSING'
                WHEN TRUNC(v_max_dt) = TRUNC(SYSDATE) THEN 'OK'
                ELSE 'LATE'
            END;

            v_hour_chk := CASE
                WHEN v_max_dt IS NULL THEN 'NA'
                WHEN TO_CHAR(v_max_dt, 'HH24:MI') <= r.UPDATE_TIME THEN 'OK'
                ELSE 'LATE'
            END;

            v_result := CASE
                WHEN v_date_chk = 'OK' AND v_hour_chk = 'OK' THEN 'SUCCESS'
                WHEN v_date_chk = 'MISSING' THEN 'FAILED'
                ELSE 'WARNING'
            END;

            INSERT INTO MONITORING (
                NU_SESSION, DT_LAST_UPDATE, SCHEMA_NAME, OBJECT_NAME,
                FREQUENCY_TYPE, ACTUAL_DATE, ESTIMATED_TIME, LIMIT_TIME,
                FINISH_TIME, DATA_VOLUME, UP_DATE_CHECK, UP_HOUR_CHECK, RESULT_UPDATE
            ) VALUES (
                p_session_id, v_max_dt, r.SCHEMA_NAME, r.OBJECT_NAME,
                r.FREQUENCY_TYPE, TRUNC(SYSDATE), r.UPDATE_TIME, r.UPDATE_TIME,
                CASE WHEN v_max_dt IS NOT NULL THEN TO_CHAR(v_max_dt, 'HH24:MI:SS') END,
                v_rows, v_date_chk, v_hour_chk, v_result
            );
        EXCEPTION
            WHEN OTHERS THEN
                INSERT INTO MONITORING (
                    NU_SESSION, SCHEMA_NAME, OBJECT_NAME, FREQUENCY_TYPE,
                    ACTUAL_DATE, ESTIMATED_TIME, UP_DATE_CHECK, UP_HOUR_CHECK,
                    RESULT_UPDATE, ERROR_MESSAGE
                ) VALUES (
                    p_session_id, r.SCHEMA_NAME, r.OBJECT_NAME, r.FREQUENCY_TYPE,
                    TRUNC(SYSDATE), r.UPDATE_TIME, 'FAILED', 'NA',
                    'FAILED', SUBSTR(SQLERRM, 1, 4000)
                );
        END;
    END LOOP;

    -- 4. Retenção opcional
    IF p_retention_days IS NOT NULL AND p_retention_days > 0 THEN
        DELETE FROM MONITORING
        WHERE  ACTUAL_DATE < TRUNC(SYSDATE) - p_retention_days;
    END IF;

    COMMIT;
END;
/
-- Задание 3. Последнее неудалённое дело о банкротстве по каждому ИНН (PostgreSQL).
-- DISTINCT убирает повторы ИНН, UNION оставляет уникальные пары (inn, id_entity)
-- из трёх категорий. По каждой паре учитываются все записи TAXPAYER.
-- До нумерации исключаются дела с заполненной DROP_DATE. Прекращённые дела остаются.
-- Внутри каждого ИНН строка с rn = 1 соответствует наибольшему ID оставшегося дела.
-- Код инспекции берётся из DEBTOR_FILE. LEFT JOIN сохраняет дело и код состояния,
-- даже если в справочнике нет строки или не заполнено название.

WITH requested AS (
    SELECT DISTINCT inn
    FROM spis_inn
),
persons AS (
    SELECT u.inn, e.id_entity
    FROM requested r
    JOIN wt_ul u ON u.inn = r.inn
    JOIN wt_entity_egrn e ON e.id = u.entity_egrn_id

    UNION

    SELECT o.inn, o.id_entity
    FROM requested r
    JOIN wt_io o ON o.inn = r.inn

    UNION

    SELECT f.inn, f.id_entity
    FROM requested r
    JOIN wt_fl f ON f.inn = r.inn
),
ranked AS (
    SELECT
        p.inn,
        d.tax_unit_code,
        d.state,
        d.id,
        ROW_NUMBER() OVER (PARTITION BY p.inn ORDER BY d.id DESC) AS rn
    FROM persons p
    JOIN taxpayer t ON t.egrn_tp_id = p.id_entity
    JOIN debtor_file d ON d.taxpayer_id = t.id
    WHERE d.drop_date IS NULL
)
SELECT k.inn, k.tax_unit_code, k.state, k.id, s.name
FROM ranked k
LEFT JOIN v_file_state s ON s.id = k.state
WHERE k.rn = 1
ORDER BY k.inn ASC;

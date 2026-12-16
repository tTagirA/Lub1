
-- 1. ОБЕСПЕЧЕНИЕ ЦЕЛОСТНОСТИ
ALTER TABLE "Post_Office"
    ADD CONSTRAINT pk_post_office PRIMARY KEY (office_code);

ALTER TABLE new_departments
    ADD CONSTRAINT pk_new_departments PRIMARY KEY (schedule_id);

ALTER TABLE work_schedules
    ADD CONSTRAINT pk_work_schedules PRIMARY KEY (schedule_id);

-- Внешние ключи: отдел и расписание не могут ссылаться
-- на несуществующее почтовое отделение
ALTER TABLE new_departments
    ADD CONSTRAINT fk_new_departments_office
    FOREIGN KEY (office_code) REFERENCES "Post_Office"(office_code);

ALTER TABLE work_schedules
    ADD CONSTRAINT fk_work_schedules_office
    FOREIGN KEY (office_code) REFERENCES "Post_Office"(office_code);

-- Проверка корректности данных (CHECK)
ALTER TABLE new_departments
    ADD CONSTRAINT chk_weekday
    CHECK (weekday BETWEEN 1 AND 7);

ALTER TABLE new_departments
    ADD CONSTRAINT chk_time
    CHECK (start_time < end_time);

ALTER TABLE work_schedules
    ADD CONSTRAINT chk_weekday_schedule
    CHECK (weekday BETWEEN 1 AND 7);

ALTER TABLE work_schedules
    ADD CONSTRAINT chk_time_schedule
    CHECK (start_time < end_time);


-- ============================================================
-- ЗАПРОСЫ ПО ВАРИАНТУ 21
-- ============================================================

-- 1. Отделения с индексом на 150 в Москве
SELECT *
FROM "Post_Office"
WHERE "index" LIKE '150%'
  AND city = 'Москва';

-- 2. Отделы, работающие без перерыва с 12:00 до 14:00
SELECT *
FROM new_departments
WHERE break_start IS NULL
   OR break_end IS NULL
   OR break_end <= '12:00'
   OR break_start >= '14:00';

-- 3. Создать таблицу с данными запроса 2 + отделения и индексы
CREATE TABLE departments_no_break_12_14 AS
SELECT d.*, p."index" AS office_index
FROM new_departments d
JOIN "Post_Office" p ON d.office_code = p.office_code
WHERE d.break_start IS NULL
   OR d.break_end IS NULL
   OR d.break_end <= '12:00'
   OR d.break_start >= '14:00';

-- 4. Добавить отделы, работающие только по чётным дням
INSERT INTO departments_no_break_12_14 (
    schedule_id, office_code, department_code, weekday,
    start_time, end_time, break_start, break_end,
    "index", city, address, office_index
)
SELECT d.schedule_id, d.office_code, d.department_code, d.weekday,
       d.start_time, d.end_time, d.break_start, d.break_end,
       d."index", d.city, d.address, p."index"
FROM new_departments d
JOIN "Post_Office" p ON d.office_code = p.office_code
WHERE d.weekday IN (2, 4, 6);

-- 5. Отделам до 10 утра увеличить перерыв на час
UPDATE departments_no_break_12_14
SET break_end = break_end + INTERVAL '1 hour'
WHERE start_time < '10:00'
  AND break_end IS NOT NULL;

-- 6. Удалить отделы, индекс которых больше 6 цифр
DELETE FROM departments_no_break_12_14
WHERE LENGTH("index") > 6;

-- 7. Посчитать отделы по выходным на каждом отделении
SELECT p.city, p."index", COUNT(*) AS weekend_departments
FROM departments_no_break_12_14 d
JOIN "Post_Office" p ON d.office_code = p.office_code
WHERE d.weekday IN (6, 7)
GROUP BY p.city, p."index";
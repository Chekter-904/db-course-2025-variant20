-- Проверки. Выполнять запросы по одному после demo.sql.
USE bookstore;

-- 1. Остатки по партиям: 12 проданных «Стульев» ушли из старой партии (10) и новой (2), возврат вернул 3
SELECT batch_id, book_id, qty_received, qty_left FROM batches ORDER BY batch_id;

-- 2. Из каких партий списана каждая позиция чека
SELECT * FROM sale_allocations ORDER BY item_id, batch_id;

-- 3. Выручка по авторам и жанрам с учётом возврата
SELECT * FROM v_top_authors;
SELECT * FROM v_top_genres;

-- 4. Остаток минус резервы (задание 4)
SELECT * FROM v_availability ORDER BY book_id;

-- 5. Продавец не видит закупочные цены (выполнять от имени root один раз, затем зайти под seller_test)
-- CREATE USER 'seller_test'@'localhost' IDENTIFIED BY 'Test_pass_2026';
-- GRANT seller_role TO 'seller_test'@'localhost';
-- SET DEFAULT ROLE seller_role TO 'seller_test'@'localhost';
-- Под seller_test:
-- SELECT * FROM v_batches_seller;        -- работает
-- SELECT purchase_price FROM batches;    -- ошибка: доступ запрещён

-- Примеры с ошибками. Выполнять по одному, раскомментировав строку.
-- INSERT INTO sale_items (sale_id,book_id,qty,unit_price) VALUES (2,3,99,610);   -- Недостаточно товара на складе
-- INSERT INTO returns (item_id,employee_id,qty) VALUES (1,1,50);                 -- Возвращаемое количество больше проданного
-- CALL reserve_book(3,1,5,24);                                                   -- Недостаточно товара для резерва

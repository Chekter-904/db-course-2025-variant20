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


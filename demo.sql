-- Демонстрационные данные. Выполнить один раз после заданий 2, 3 и 4.
-- Даты отсчитываются от дня запуска.
USE bookstore;

INSERT INTO publishers (name) VALUES ('АСТ'),('Эксмо');
INSERT INTO genres (name) VALUES ('Роман'),('Фантастика'),('Детектив');
INSERT INTO authors (full_name) VALUES ('Илья Ильф'),('Евгений Петров'),('Михаил Булгаков'),('Аркадий Стругацкий'),('Борис Стругацкий');
INSERT INTO books (isbn,title,publisher_id,genre_id,retail_price) VALUES
('978-5-17-000001-1','Двенадцать стульев',1,1,450),
('978-5-17-000002-8','Пикник на обочине',1,2,520),
('978-5-04-000003-5','Мастер и Маргарита',2,1,610);
INSERT INTO book_authors VALUES (1,1),(1,2),(2,4),(2,5),(3,3);
INSERT INTO suppliers (name,phone) VALUES ('Книготорг','+74950000001'),('Опт-Книга','+74950000002');
INSERT INTO batches (book_id,supplier_id,received_at,qty_received,qty_left,purchase_price) VALUES
(1,1,CURDATE() - INTERVAL 60 DAY,10,10,250),
(1,2,CURDATE() - INTERVAL 20 DAY,10,10,270),
(2,1,CURDATE() - INTERVAL 60 DAY,15,15,300),
(3,2,CURDATE() - INTERVAL 30 DAY,8,8,350);
INSERT INTO customers (full_name,phone,email) VALUES ('Иванов Пётр','+79001112233','ivanov@example.com');
INSERT INTO employees (full_name,login) VALUES ('Орлова Мария','orlova'),('Попов Игорь','popov');
INSERT INTO shifts (employee_id,starts_at,ends_at) VALUES
(1, NOW() - INTERVAL 3 DAY, NOW() - INTERVAL 3 DAY + INTERVAL 12 HOUR);
INSERT INTO promotions (name,discount_percent,starts_on,ends_on,genre_id) VALUES
('Неделя фантастики',10,CURDATE() - INTERVAL 7 DAY,CURDATE() + INTERVAL 30 DAY,2);

-- Продажа 1: Мария продаёт Петру 12 «Стульев» и «Пикник» со скидкой 10% (520 → 468)
INSERT INTO sales (customer_id,employee_id,shift_id,sold_at) VALUES (1,1,1,NOW() - INTERVAL 3 DAY);
INSERT INTO sale_items (sale_id,book_id,qty,unit_price,promo_id) VALUES (1,1,12,450,NULL),(1,2,1,468,1);
-- Продажа 2: Игорь продаёт «Мастера и Маргариту» без клиента
INSERT INTO sales (customer_id,employee_id,sold_at) VALUES (NULL,2,NOW() - INTERVAL 1 DAY);
INSERT INTO sale_items (sale_id,book_id,qty,unit_price) VALUES (2,3,1,610);
-- Возврат трёх «Стульев» из первой позиции (брак)
INSERT INTO returns (item_id,employee_id,qty,reason) VALUES (1,1,3,'брак');
-- Онлайн-резерв: 5 экземпляров «Мастера и Маргариты» на сутки
CALL reserve_book(3,1,5,24);

-- Задание 3: триггеры, отчёты, права. Запускать после zadanie2
USE bookstore;

DELIMITER $$
-- Перед продажей проверяем, что товара хватает
CREATE TRIGGER trg_item_check BEFORE INSERT ON sale_items FOR EACH ROW
BEGIN
  DECLARE v_stock INT;
  SELECT COALESCE(SUM(qty_left),0) INTO v_stock FROM batches WHERE book_id = NEW.book_id;
  IF v_stock < NEW.qty THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Недостаточно товара на складе';
  END IF;
END$$

-- Продажа: списываем остаток по партиям, старые партии первыми
CREATE TRIGGER trg_item_sell AFTER INSERT ON sale_items FOR EACH ROW
BEGIN
  DECLARE v_need INT DEFAULT NEW.qty;
  DECLARE v_batch INT;
  DECLARE v_left INT;
  DECLARE v_take INT;
  DECLARE done INT DEFAULT 0;
  DECLARE cur CURSOR FOR
    SELECT batch_id, qty_left FROM batches
    WHERE book_id = NEW.book_id AND qty_left > 0
    ORDER BY received_at, batch_id FOR UPDATE;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

  OPEN cur;
  read_loop: LOOP
    FETCH cur INTO v_batch, v_left;
    IF done = 1 OR v_need = 0 THEN LEAVE read_loop; END IF;
    SET v_take = LEAST(v_left, v_need);
    UPDATE batches SET qty_left = qty_left - v_take WHERE batch_id = v_batch;
    INSERT INTO sale_allocations (item_id, batch_id, qty) VALUES (NEW.item_id, v_batch, v_take);
    SET v_need = v_need - v_take;
  END LOOP;
  CLOSE cur;
END$$

-- Возврат: нельзя вернуть больше, чем продано
CREATE TRIGGER trg_return_check BEFORE INSERT ON returns FOR EACH ROW
BEGIN
  DECLARE v_free INT;
  SELECT COALESCE(SUM(qty - qty_returned),0) INTO v_free FROM sale_allocations WHERE item_id = NEW.item_id;
  IF NEW.qty > v_free THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Возвращаемое количество больше проданного';
  END IF;
END$$

-- Возврат: возвращаем остаток в партии, из которых списывали
CREATE TRIGGER trg_return_restock AFTER INSERT ON returns FOR EACH ROW
BEGIN
  DECLARE v_need INT DEFAULT NEW.qty;
  DECLARE v_batch INT;
  DECLARE v_free INT;
  DECLARE v_give INT;
  DECLARE done INT DEFAULT 0;
  DECLARE cur CURSOR FOR
    SELECT batch_id, qty - qty_returned FROM sale_allocations
    WHERE item_id = NEW.item_id AND qty > qty_returned ORDER BY batch_id DESC;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

  OPEN cur;
  read_loop: LOOP
    FETCH cur INTO v_batch, v_free;
    IF done = 1 OR v_need = 0 THEN LEAVE read_loop; END IF;
    SET v_give = LEAST(v_free, v_need);
    UPDATE batches SET qty_left = qty_left + v_give WHERE batch_id = v_batch;
    UPDATE sale_allocations SET qty_returned = qty_returned + v_give
      WHERE item_id = NEW.item_id AND batch_id = v_batch;
    SET v_need = v_need - v_give;
  END LOOP;
  CLOSE cur;
END$$
DELIMITER ;

-- Выручка по позициям с учётом возвратов
CREATE VIEW v_item_revenue AS
SELECT i.item_id, i.book_id,
       (i.qty - COALESCE((SELECT SUM(r.qty) FROM returns r WHERE r.item_id = i.item_id),0)) * i.unit_price AS revenue
FROM sale_items i;

-- Топ авторов по выручке (если авторов несколько, выручка засчитывается каждому)
CREATE VIEW v_top_authors AS
SELECT a.full_name, SUM(r.revenue) AS revenue
FROM v_item_revenue r
JOIN book_authors ba ON ba.book_id = r.book_id
JOIN authors a ON a.author_id = ba.author_id
GROUP BY a.author_id, a.full_name
ORDER BY revenue DESC;

CREATE VIEW v_top_genres AS
SELECT g.name AS genre, SUM(r.revenue) AS revenue
FROM v_item_revenue r
JOIN books b ON b.book_id = r.book_id
JOIN genres g ON g.genre_id = b.genre_id
GROUP BY g.genre_id, g.name
ORDER BY revenue DESC;

-- Для продавца: остатки и партии без закупочных цен
CREATE VIEW v_stock AS
SELECT b.book_id, b.isbn, b.title, b.retail_price, COALESCE(SUM(bt.qty_left),0) AS in_stock
FROM books b LEFT JOIN batches bt ON bt.book_id = b.book_id
GROUP BY b.book_id, b.isbn, b.title, b.retail_price;

CREATE VIEW v_batches_seller AS
SELECT batch_id, book_id, received_at, qty_left FROM batches;

DROP ROLE IF EXISTS seller_role;
CREATE ROLE seller_role;
GRANT SELECT ON bookstore.books TO seller_role;
GRANT SELECT ON bookstore.v_stock TO seller_role;
GRANT SELECT ON bookstore.v_batches_seller TO seller_role;
GRANT SELECT ON bookstore.promotions TO seller_role;
GRANT SELECT, INSERT ON bookstore.sales TO seller_role;
GRANT SELECT, INSERT ON bookstore.sale_items TO seller_role;
GRANT SELECT, INSERT ON bookstore.returns TO seller_role;

-- Проверка
INSERT INTO sales (customer_id, employee_id, shift_id, sold_at) VALUES (1,1,1,'2026-12-01 12:00');
INSERT INTO sale_items (sale_id, book_id, qty, unit_price, promo_id) VALUES
(1,1,12,450,NULL),   -- 10 из первой партии и 2 из второй
(1,2,1,468,1);       -- фантастика со скидкой 10%
INSERT INTO returns (item_id, employee_id, qty, reason) VALUES (1,1,3,'брак');

SELECT batch_id, book_id, qty_left FROM batches;
SELECT * FROM sale_allocations;
SELECT * FROM v_top_authors;
SELECT * FROM v_top_genres;
SELECT * FROM v_stock;

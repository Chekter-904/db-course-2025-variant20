-- Задание 4: миграция для онлайн-магазина с резервированием
USE bookstore;

-- БЫЛО: канала продажи нет, резервов нет
SHOW CREATE TABLE sales\G

-- СТАЛО
ALTER TABLE sales ADD COLUMN channel ENUM('shop','online') NOT NULL DEFAULT 'shop' AFTER shift_id;
ALTER TABLE customers ADD COLUMN email VARCHAR(100) NULL, ADD UNIQUE INDEX uq_customers_email (email);

CREATE TABLE reservations (
  reservation_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  customer_id INT NOT NULL,
  qty INT NOT NULL CHECK (qty > 0),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NOT NULL,
  status ENUM('active','done','cancelled','expired') NOT NULL DEFAULT 'active',
  INDEX idx_res_active (book_id, status, expires_at),
  FOREIGN KEY (book_id) REFERENCES books(book_id),
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- Доступно к заказу = остаток минус активные резервы
CREATE VIEW v_availability AS
SELECT s.book_id, s.title, s.in_stock,
       COALESCE(r.reserved,0) AS reserved,
       s.in_stock - COALESCE(r.reserved,0) AS available
FROM v_stock s
LEFT JOIN (SELECT book_id, SUM(qty) AS reserved FROM reservations
           WHERE status = 'active' AND expires_at > NOW() GROUP BY book_id) r
  ON r.book_id = s.book_id;

-- Резерв делаем в транзакции, строка книги блокируется, чтобы два покупателя не взяли последний экземпляр
DELIMITER $$
CREATE PROCEDURE reserve_book(IN p_book INT, IN p_customer INT, IN p_qty INT, IN p_hours INT)
BEGIN
  DECLARE v_avail INT;
  START TRANSACTION;
  SELECT book_id INTO @lock FROM books WHERE book_id = p_book FOR UPDATE;
  SELECT available INTO v_avail FROM v_availability WHERE book_id = p_book;
  IF v_avail < p_qty THEN
    ROLLBACK;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Недостаточно товара для резерва';
  END IF;
  INSERT INTO reservations (book_id, customer_id, qty, expires_at)
  VALUES (p_book, p_customer, p_qty, NOW() + INTERVAL p_hours HOUR);
  COMMIT;
END$$
DELIMITER ;

-- Просроченные резервы закрываем по расписанию
CREATE EVENT ev_expire_reservations ON SCHEDULE EVERY 10 MINUTE
DO UPDATE reservations SET status = 'expired' WHERE status = 'active' AND expires_at <= NOW();

-- Проверка
CALL reserve_book(3, 1, 5, 24);
SELECT * FROM v_availability WHERE book_id = 3;
CALL reserve_book(3, 1, 5, 24);

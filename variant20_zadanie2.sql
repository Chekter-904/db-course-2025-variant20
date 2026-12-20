-- Задание 2: полная схема (16 таблиц) и тестовые данные
DROP DATABASE IF EXISTS bookstore;
CREATE DATABASE bookstore CHARACTER SET utf8mb4;
USE bookstore;

CREATE TABLE publishers (publisher_id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(100) NOT NULL UNIQUE);
CREATE TABLE genres (genre_id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(50) NOT NULL UNIQUE);
CREATE TABLE authors (author_id INT AUTO_INCREMENT PRIMARY KEY, full_name VARCHAR(150) NOT NULL);

CREATE TABLE books (
  book_id INT AUTO_INCREMENT PRIMARY KEY,
  isbn VARCHAR(17) NOT NULL UNIQUE,
  title VARCHAR(200) NOT NULL,
  publisher_id INT NOT NULL,
  genre_id INT NOT NULL,
  retail_price DECIMAL(8,2) NOT NULL CHECK (retail_price > 0),
  FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id),
  FOREIGN KEY (genre_id) REFERENCES genres(genre_id)
);

CREATE TABLE book_authors (
  book_id INT NOT NULL,
  author_id INT NOT NULL,
  PRIMARY KEY (book_id, author_id),
  FOREIGN KEY (book_id) REFERENCES books(book_id),
  FOREIGN KEY (author_id) REFERENCES authors(author_id)
);

CREATE TABLE suppliers (
  supplier_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  phone VARCHAR(20)
);

-- Партии поставки: тут же закупочная цена и остаток партии
CREATE TABLE batches (
  batch_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  supplier_id INT NOT NULL,
  received_at DATE NOT NULL,
  qty_received INT NOT NULL CHECK (qty_received > 0),
  qty_left INT NOT NULL CHECK (qty_left >= 0),
  purchase_price DECIMAL(8,2) NOT NULL,
  INDEX idx_batches_book (book_id, received_at),
  FOREIGN KEY (book_id) REFERENCES books(book_id),
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
);

CREATE TABLE customers (
  customer_id INT AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(150) NOT NULL,
  phone VARCHAR(20) UNIQUE
);

CREATE TABLE employees (
  employee_id INT AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(100) NOT NULL,
  login VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE shifts (
  shift_id INT AUTO_INCREMENT PRIMARY KEY,
  employee_id INT NOT NULL,
  starts_at DATETIME NOT NULL,
  ends_at DATETIME NOT NULL,
  CHECK (ends_at > starts_at),
  FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
);

CREATE TABLE promotions (
  promo_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  discount_percent DECIMAL(5,2) NOT NULL CHECK (discount_percent BETWEEN 1 AND 90),
  starts_on DATE NOT NULL,
  ends_on DATE NOT NULL,
  genre_id INT NULL,
  FOREIGN KEY (genre_id) REFERENCES genres(genre_id)
);

CREATE TABLE sales (
  sale_id INT AUTO_INCREMENT PRIMARY KEY,
  customer_id INT NULL,
  employee_id INT NOT NULL,
  shift_id INT NULL,
  sold_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_sales_date (sold_at),
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
  FOREIGN KEY (employee_id) REFERENCES employees(employee_id),
  FOREIGN KEY (shift_id) REFERENCES shifts(shift_id)
);

CREATE TABLE sale_items (
  item_id INT AUTO_INCREMENT PRIMARY KEY,
  sale_id INT NOT NULL,
  book_id INT NOT NULL,
  qty INT NOT NULL CHECK (qty > 0),
  unit_price DECIMAL(8,2) NOT NULL,
  promo_id INT NULL,
  INDEX idx_items_book (book_id),
  FOREIGN KEY (sale_id) REFERENCES sales(sale_id),
  FOREIGN KEY (book_id) REFERENCES books(book_id),
  FOREIGN KEY (promo_id) REFERENCES promotions(promo_id)
);

-- Из каких партий списан товар (нужно, чтобы вернуть остаток при возврате)
CREATE TABLE sale_allocations (
  item_id INT NOT NULL,
  batch_id INT NOT NULL,
  qty INT NOT NULL,
  qty_returned INT NOT NULL DEFAULT 0,
  PRIMARY KEY (item_id, batch_id),
  FOREIGN KEY (item_id) REFERENCES sale_items(item_id),
  FOREIGN KEY (batch_id) REFERENCES batches(batch_id)
);

CREATE TABLE returns (
  return_id INT AUTO_INCREMENT PRIMARY KEY,
  item_id INT NOT NULL,
  employee_id INT NOT NULL,
  qty INT NOT NULL CHECK (qty > 0),
  returned_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  reason VARCHAR(200),
  FOREIGN KEY (item_id) REFERENCES sale_items(item_id),
  FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
);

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
(1,1,'2026-10-01',10,10,250),(1,2,'2026-11-15',10,10,270),
(2,1,'2026-10-01',15,15,300),(3,2,'2026-11-01',8,8,350);
INSERT INTO customers (full_name,phone) VALUES ('Иванов Пётр','+79001112233');
INSERT INTO employees (full_name,login) VALUES ('Орлова Мария','orlova'),('Попов Игорь','popov');
INSERT INTO shifts (employee_id,starts_at,ends_at) VALUES (1,'2026-12-01 09:00','2026-12-01 21:00');
INSERT INTO promotions (name,discount_percent,starts_on,ends_on,genre_id) VALUES ('Неделя фантастики',10,'2026-12-01','2026-12-31',2);

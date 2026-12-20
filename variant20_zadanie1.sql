-- Вариант 20 «Книжный магазин». Задание 1: нормализация. MySQL 8.0
DROP DATABASE IF EXISTS bookstore_norm;
CREATE DATABASE bookstore_norm CHARACTER SET utf8mb4;
USE bookstore_norm;

-- Исходная «плоская» таблица из Excel (последний столбец в задании обрезан, считаю его количеством)
CREATE TABLE flat_sales (
  book VARCHAR(200), authors VARCHAR(300), publisher VARCHAR(100), isbn VARCHAR(17),
  genre VARCHAR(50), price DECIMAL(8,2), stock INT, seller VARCHAR(100),
  receipt INT, sold_on DATE, qty INT
);
INSERT INTO flat_sales VALUES
('Двенадцать стульев','Илья Ильф, Евгений Петров','АСТ','978-5-17-000001-1','Роман',450,20,'Орлова Мария',1001,'2026-12-01',2),
('Пикник на обочине','Аркадий Стругацкий, Борис Стругацкий','АСТ','978-5-17-000002-8','Фантастика',520,15,'Орлова Мария',1001,'2026-12-01',1),
('Мастер и Маргарита','Михаил Булгаков','Эксмо','978-5-04-000003-5','Роман',610,8,'Попов Игорь',1002,'2026-12-02',1);

-- Результат (3НФ/BCNF)
CREATE TABLE publishers (publisher_id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(100) NOT NULL UNIQUE);
CREATE TABLE genres (genre_id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(50) NOT NULL UNIQUE);
CREATE TABLE authors (author_id INT AUTO_INCREMENT PRIMARY KEY, full_name VARCHAR(150) NOT NULL UNIQUE);
CREATE TABLE books (
  isbn VARCHAR(17) PRIMARY KEY, title VARCHAR(200) NOT NULL, publisher_id INT NOT NULL, genre_id INT NOT NULL,
  price DECIMAL(8,2) NOT NULL, stock INT NOT NULL,
  FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id),
  FOREIGN KEY (genre_id) REFERENCES genres(genre_id));
CREATE TABLE book_authors (
  isbn VARCHAR(17), author_id INT, PRIMARY KEY (isbn, author_id),
  FOREIGN KEY (isbn) REFERENCES books(isbn), FOREIGN KEY (author_id) REFERENCES authors(author_id));
CREATE TABLE sellers (seller_id INT AUTO_INCREMENT PRIMARY KEY, full_name VARCHAR(100) NOT NULL UNIQUE);
CREATE TABLE receipts (receipt_no INT PRIMARY KEY, seller_id INT NOT NULL, sold_on DATE NOT NULL,
  FOREIGN KEY (seller_id) REFERENCES sellers(seller_id));
CREATE TABLE receipt_items (
  receipt_no INT, isbn VARCHAR(17), qty INT NOT NULL, PRIMARY KEY (receipt_no, isbn),
  FOREIGN KEY (receipt_no) REFERENCES receipts(receipt_no), FOREIGN KEY (isbn) REFERENCES books(isbn));

-- Перенос данных
INSERT INTO publishers (name) SELECT DISTINCT publisher FROM flat_sales;
INSERT INTO genres (name) SELECT DISTINCT genre FROM flat_sales;
INSERT INTO sellers (full_name) SELECT DISTINCT seller FROM flat_sales;
INSERT INTO books
SELECT DISTINCT f.isbn, f.book, p.publisher_id, g.genre_id, f.price, f.stock
FROM flat_sales f JOIN publishers p ON p.name = f.publisher JOIN genres g ON g.name = f.genre;

-- Авторы записаны через запятую, разбиваем на строки
CREATE TEMPORARY TABLE tmp_ba AS
WITH RECURSIVE s AS (
  SELECT DISTINCT isbn, SUBSTRING_INDEX(authors, ',', 1) AS author,
         SUBSTRING(authors, CHAR_LENGTH(SUBSTRING_INDEX(authors, ',', 1)) + 2) AS rest
  FROM flat_sales
  UNION ALL
  SELECT isbn, SUBSTRING_INDEX(rest, ',', 1),
         SUBSTRING(rest, CHAR_LENGTH(SUBSTRING_INDEX(rest, ',', 1)) + 2)
  FROM s WHERE rest <> ''
)
SELECT isbn, TRIM(author) AS author FROM s;
INSERT INTO authors (full_name) SELECT DISTINCT author FROM tmp_ba;
INSERT INTO book_authors SELECT t.isbn, a.author_id FROM tmp_ba t JOIN authors a ON a.full_name = t.author;

INSERT INTO receipts SELECT DISTINCT f.receipt, s.seller_id, f.sold_on
FROM flat_sales f JOIN sellers s ON s.full_name = f.seller;
INSERT INTO receipt_items SELECT receipt, isbn, qty FROM flat_sales;

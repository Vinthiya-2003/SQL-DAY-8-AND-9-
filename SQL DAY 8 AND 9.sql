create database day8_q1;
use day8_q1;
CREATE TABLE promotions (
  emp_id INT, name VARCHAR(50), role VARCHAR(50),
  salary INT, promotion_date DATE, manager_id INT
);

INSERT INTO promotions VALUES
(1, 'Asha', 'Analyst', 40000, '2021-01-01', 4),
(1, 'Asha', 'Sr Analyst', 50000, '2022-02-01', 4),
(1, 'Asha', 'Lead', 65000, '2023-04-01', 5),
(2, 'Ravi', 'Engineer', 42000, '2021-06-01', 4),
(2, 'Ravi', 'Sr Engineer', 58000, '2022-06-01', 5);

-- Chronological promotions
SELECT *, ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY promotion_date) AS row_num
FROM promotions;

-- Compare salary changes
SELECT emp_id, role,
  salary,
  LAG(salary) OVER (PARTITION BY emp_id ORDER BY promotion_date) AS prev_salary
FROM promotions;

-- Time between promotions
WITH diff AS (
  SELECT emp_id, promotion_date,
         LAG(promotion_date) OVER (PARTITION BY emp_id ORDER BY promotion_date) AS prev_date
  FROM promotions
)
SELECT emp_id, promotion_date, prev_date,
       JULIANDAY(promotion_date) - JULIANDAY(prev_date) AS days_between
FROM diff
WHERE prev_date IS NOT NULL;

-- Recursive manager chain
WITH RECURSIVE hierarchy AS (
  SELECT emp_id, manager_id FROM promotions WHERE emp_id = 1
  UNION
  SELECT p.emp_id, p.manager_id
  FROM promotions p JOIN hierarchy h ON p.emp_id = h.manager_id
)
SELECT * FROM hierarchy;

-- Fastest promotions (lower days = faster)
WITH promo_diff AS (
  SELECT emp_id,
         JULIANDAY(MAX(promotion_date)) - JULIANDAY(MIN(promotion_date)) AS total_days
  FROM promotions GROUP BY emp_id
)
SELECT *, RANK() OVER (ORDER BY total_days) AS rank
FROM promo_diff;

create database day8_q2;
use day8_q2;
CREATE TABLE locations (
  loc_id INT, name TEXT, parent_id INT
);

CREATE TABLE sales (
  loc_id INT, sale_date DATE, revenue INT
);

INSERT INTO locations VALUES
(1, 'India', NULL), (2, 'Tamil Nadu', 1), (3, 'Chennai', 2),
(4, 'Karnataka', 1), (5, 'Bangalore', 4);

INSERT INTO sales VALUES
(3, '2025-07-28', 20000), (3, '2025-08-04', 30000),
(5, '2025-07-28', 15000), (5, '2025-08-04', 28000);

-- Recursive location tree
WITH RECURSIVE loc_tree AS (
  SELECT loc_id, name, parent_id, name AS path FROM locations WHERE parent_id IS NULL
  UNION ALL
  SELECT l.loc_id, l.name, l.parent_id, t.path || ' → ' || l.name
  FROM locations l JOIN loc_tree t ON l.parent_id = t.loc_id
)
SELECT * FROM loc_tree;

-- Weekly revenue CTE
WITH week_sales AS (
  SELECT loc_id, STRFTIME('%Y-%W', sale_date) AS week, SUM(revenue) AS total
  FROM sales GROUP BY loc_id, week
)
SELECT * FROM week_sales;

-- Compare current and previous week
WITH ranked AS (
  SELECT loc_id, STRFTIME('%Y-%W', sale_date) AS week, SUM(revenue) AS revenue
  FROM sales GROUP BY loc_id, week
)
SELECT *, LAG(revenue) OVER (PARTITION BY loc_id ORDER BY week) AS prev_week
FROM ranked;

-- Rank regions by revenue
SELECT loc_id, SUM(revenue) AS total,
  RANK() OVER (ORDER BY SUM(revenue) DESC) AS rank
FROM sales GROUP BY loc_id;

create database day8_q3;
use day8_q3;
CREATE TABLE grades (
  student_id INT, subject TEXT, semester INT, marks INT
);

INSERT INTO grades VALUES
(1, 'Math', 1, 80), (1, 'Math', 2, 85),
(1, 'Science', 1, 78), (1, 'Science', 2, 82),
(2, 'Math', 1, 90), (2, 'Math', 2, 92);

-- Rank students per subject
SELECT subject, semester, student_id, marks,
  RANK() OVER (PARTITION BY subject, semester ORDER BY marks DESC) AS rank
FROM grades;

-- Compare marks across semesters
SELECT *, 
  LAG(marks) OVER (PARTITION BY student_id, subject ORDER BY semester) AS prev_marks
FROM grades;

-- Attempt order
SELECT *, ROW_NUMBER() OVER (PARTITION BY student_id, subject ORDER BY semester) AS attempt_no
FROM grades;

create database day8_q4;
use day8_q4;
CREATE TABLE categories (
  cat_id INT, name TEXT, parent_id INT
);

CREATE TABLE products (
  prod_id INT, name TEXT, cat_id INT
);

INSERT INTO categories VALUES
(1, 'Electronics', NULL), (2, 'Phones', 1), (3, 'Laptops', 1);

INSERT INTO products VALUES
(1, 'iPhone', 2), (2, 'Dell', 3), (3, 'Pixel', 2);

-- Category tree
WITH RECURSIVE cat_tree AS (
  SELECT cat_id, name, parent_id, name AS path FROM categories WHERE parent_id IS NULL
  UNION ALL
  SELECT c.cat_id, c.name, c.parent_id, t.path || ' → ' || c.name
  FROM categories c JOIN cat_tree t ON c.parent_id = t.cat_id
)
SELECT * FROM cat_tree;

-- Product count per category
SELECT cat_id, COUNT(*) AS product_count,
  RANK() OVER (ORDER BY COUNT(*) DESC) AS rank
FROM products GROUP BY cat_id;

create database day8_q5;
use day8_q5;
CREATE TABLE orders (
  cust_id INT, stage TEXT, timestamp TEXT
);

INSERT INTO orders VALUES
(1, 'Placed', '2025-08-01 10:00'), (1, 'Packed', '2025-08-01 11:00'),
(1, 'Shipped', '2025-08-01 13:00'), (1, 'Delivered', '2025-08-01 17:00');

-- Order of events
SELECT *, ROW_NUMBER() OVER (PARTITION BY cust_id ORDER BY timestamp) AS step
FROM orders;

-- Time between steps
SELECT *, 
  LAG(timestamp) OVER (PARTITION BY cust_id ORDER BY timestamp) AS prev_time
FROM orders;

create database day8_q6;
use day8_q6;
CREATE TABLE escalations (
  case_id INT, agent TEXT, level TEXT, timestamp TEXT
);

INSERT INTO escalations VALUES
(101, 'Amit', 'Agent', '2025-08-01 10:00'),
(101, 'Priya', 'Supervisor', '2025-08-01 10:30'),
(101, 'Kumar', 'Manager', '2025-08-01 11:00');

-- Escalation steps
SELECT *, ROW_NUMBER() OVER (PARTITION BY case_id ORDER BY timestamp) AS step
FROM escalations;

-- Recursive flow
WITH RECURSIVE esc_chain AS (
  SELECT case_id, agent, level FROM escalations WHERE level = 'Agent'
  UNION ALL
  SELECT e.case_id, e.agent, e.level
  FROM escalations e JOIN esc_chain c ON e.case_id = c.case_id AND e.level > c.level
)
SELECT * FROM esc_chain;

create database day8_q7;
use day8_q7;
CREATE TABLE courses (
  course_id TEXT, course_name TEXT, prerequisite TEXT
);

INSERT INTO courses VALUES
('C1', 'Intro to Programming', NULL),
('C2', 'Data Structures', 'C1'),
('C3', 'Algorithms', 'C2');

-- Course path
WITH RECURSIVE prereq_path AS (
  SELECT course_id, course_name, prerequisite FROM courses WHERE prerequisite IS NULL
  UNION ALL
  SELECT c.course_id, c.course_name, c.prerequisite
  FROM courses c JOIN prereq_path p ON c.prerequisite = p.course_id
)
SELECT * FROM prereq_path;

create database day8_q8;
use day8_q8;
CREATE TABLE org (
  emp_id INT, name TEXT, manager_id INT
);

INSERT INTO org VALUES
(1, 'CEO', NULL), (2, 'VP', 1), (3, 'Manager', 2), (4, 'Staff', 3);

-- Full org chart
WITH RECURSIVE org_tree AS (
  SELECT emp_id, name, manager_id, name AS path FROM org WHERE manager_id IS NULL
  UNION ALL
  SELECT o.emp_id, o.name, o.manager_id, t.path || ' → ' || o.name
  FROM org o JOIN org_tree t ON o.manager_id = t.emp_id
)
SELECT * FROM org_tree;

-- Count subordinates
SELECT manager_id, COUNT(*) AS total_subs
FROM org WHERE manager_id IS NOT NULL
GROUP BY manager_id;

create database day8_q9;
use day8_q9;
CREATE TABLE product_sales (
  prod_id INT, week TEXT, sales INT
);

INSERT INTO product_sales VALUES
(1, '2025-W30', 300), (1, '2025-W31', 400),
(2, '2025-W30', 500), (2, '2025-W31', 450);

-- Rank products by week
SELECT *, RANK() OVER (PARTITION BY week ORDER BY sales DESC) AS rank
FROM product_sales;

-- LAG to track previous rank
WITH ranked AS (
  SELECT prod_id, week, sales,
    RANK() OVER (PARTITION BY week ORDER BY sales DESC) AS rank
  FROM product_sales
)
SELECT *, LAG(rank) OVER (PARTITION BY prod_id ORDER BY week) AS prev_rank
FROM ranked;

create database day8_q10;
use day8_q10;
CREATE TABLE documents (
  doc_id INT, version INT, content TEXT, dependency INT
);

INSERT INTO documents VALUES
(1, 1, 'Intro', NULL), (1, 2, 'Intro v2', 1),
(2, 1, 'Guide', NULL), (2, 2, 'Guide v2', 1);

-- Versions list
SELECT *, ROW_NUMBER() OVER (PARTITION BY doc_id ORDER BY version DESC) AS row_num
FROM documents;

-- Compare changes
SELECT *, LAG(content) OVER (PARTITION BY doc_id ORDER BY version) AS prev_version
FROM documents;

-- Dependency chain
WITH RECURSIVE dep_chain AS (
  SELECT doc_id, version, content, dependency FROM documents WHERE version = 1
  UNION ALL
  SELECT d.doc_id, d.version, d.content, d.dependency
  FROM documents d JOIN dep_chain c ON d.dependency = c.version AND d.doc_id = c.doc_id
)
SELECT * FROM dep_chain;

create database day9_q1;
use day9_q1;
CREATE TABLE fact_sales (
  sale_id INT, date_id INT, store_id INT, product_id INT, customer_id INT, amount DECIMAL
);

CREATE TABLE dim_time (
  date_id INT, date DATE, month INT, quarter INT, year INT
);

CREATE TABLE dim_store (
  store_id INT, store_name VARCHAR(50), city VARCHAR(30)
);

CREATE TABLE dim_product (
  product_id INT, product_name VARCHAR(50), category VARCHAR(30)
);

CREATE TABLE dim_customer (
  customer_id INT, customer_name VARCHAR(50), segment VARCHAR(20)
);
INSERT INTO fact_sales VALUES (1, 101, 201, 301, 401, 500.00);
INSERT INTO dim_time VALUES (101, '2025-08-01', 8, 3, 2025);
INSERT INTO dim_store VALUES (201, 'SuperMart', 'Chennai');
INSERT INTO dim_product VALUES (301, 'Milk', 'Dairy');
INSERT INTO dim_customer VALUES (401, 'Arun', 'Retail');
-- Monthly Sales Report
SELECT t.month, SUM(s.amount) AS total_sales
FROM fact_sales s
JOIN dim_time t ON s.date_id = t.date_id
GROUP BY t.month;

-- Quarterly Sales by Store
SELECT t.quarter, st.store_name, SUM(amount)
FROM fact_sales s
JOIN dim_time t ON s.date_id = t.date_id
JOIN dim_store st ON s.store_id = st.store_id
GROUP BY t.quarter, st.store_name;


create database day9_q2;
use day9_q2;
CREATE TABLE products (product_id INT, name TEXT, category_id INT);
CREATE TABLE categories (category_id INT, category_name TEXT);
CREATE TABLE customers (customer_id INT, name TEXT);
CREATE TABLE orders (order_id INT, customer_id INT, order_date DATE);
CREATE TABLE order_items (order_item_id INT, order_id INT, product_id INT, qty INT, price DECIMAL);
INSERT INTO categories VALUES (1, 'Electronics');
INSERT INTO products VALUES (1001, 'Headphones', 1);
INSERT INTO customers VALUES (501, 'Anita');
INSERT INTO orders VALUES (9001, 501, '2025-07-01');
INSERT INTO order_items VALUES (1, 9001, 1001, 2, 1500);
-- Top-selling products
SELECT p.name, SUM(oi.qty) AS total_sold
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY p.name
ORDER BY total_sold DESC;


create database day9_q3;
use day9_q3;
CREATE TABLE dim_time (time_id INT, date DATE);
CREATE TABLE dim_doctor (doctor_id INT, name TEXT, department TEXT);
CREATE TABLE dim_patient (patient_id INT, name TEXT, age INT);
CREATE TABLE fact_visits (
  visit_id INT, time_id INT, doctor_id INT, patient_id INT,
  wait_time INT
);
INSERT INTO dim_doctor VALUES (1, 'Dr. Kumar', 'Cardiology');
INSERT INTO dim_patient VALUES (1, 'Rita', 45);
INSERT INTO dim_time VALUES (1, '2025-08-01');
INSERT INTO fact_visits VALUES (1, 1, 1, 1, 30);
-- Average wait time per doctor
SELECT d.name, AVG(f.wait_time) AS avg_wait
FROM fact_visits f
JOIN dim_doctor d ON f.doctor_id = d.doctor_id
GROUP BY d.name;


create database day9_q4;
use day9_q4;
CREATE TABLE dim_student (student_id INT, name TEXT, department TEXT);
CREATE TABLE dim_subject (subject_id INT, name TEXT);
CREATE TABLE dim_time (time_id INT, semester TEXT);
CREATE TABLE fact_scores (
  score_id INT, student_id INT, subject_id INT, time_id INT,
  score INT
);
INSERT INTO dim_student VALUES (1, 'Amit', 'CS');
INSERT INTO dim_subject VALUES (101, 'Math');
INSERT INTO dim_time VALUES (1, 'Sem1');
INSERT INTO fact_scores VALUES (1, 1, 101, 1, 85);
SELECT s.name, AVG(g.marks) FROM grades g
JOIN semester s ON g.sem_id = s.id GROUP BY s.name;


create database day9_q5;
use day9_q5;
CREATE TABLE hotel (id INT, name TEXT, city TEXT);
CREATE TABLE guest (id INT, name TEXT);
CREATE TABLE time (id INT, month TEXT);
CREATE TABLE bookings (id INT, hotel_id INT, guest_id INT, time_id INT, nights INT);
INSERT INTO hotel VALUES (1, 'Taj', 'Delhi');
INSERT INTO guest VALUES (1, 'Ravi');
INSERT INTO time VALUES (1, 'August');
INSERT INTO bookings VALUES (1, 1, 1, 1, 3);
SELECT h.name, COUNT(*) FROM bookings b
JOIN hotel h ON b.hotel_id = h.id GROUP BY h.name;

create database day9_q6;
use day9_q6;
CREATE TABLE student (id INT, name TEXT);
CREATE TABLE course (id INT, name TEXT);
CREATE TABLE term (id INT, name TEXT);
CREATE TABLE enrollments (id INT, stu_id INT, course_id INT, term_id INT);
INSERT INTO student VALUES (1, 'Divya');
INSERT INTO course VALUES (1, 'Python');
INSERT INTO term VALUES (1, '2025 Spring');
INSERT INTO enrollments VALUES (1, 1, 1, 1);
SELECT c.name, COUNT(*) FROM enrollments e
JOIN course c ON e.course_id = c.id GROUP BY c.name;

create database day9_q7;
use day9_q7;
CREATE TABLE customer (id INT, name TEXT);
CREATE TABLE account (id INT, type TEXT);
CREATE TABLE time (id INT, month TEXT);
CREATE TABLE transactions (id INT, cust_id INT, acc_id INT, time_id INT, amount DECIMAL);
INSERT INTO customer VALUES (1, 'Kiran');
INSERT INTO account VALUES (1, 'Savings');
INSERT INTO time VALUES (1, 'August');
INSERT INTO transactions VALUES (1, 1, 1, 1, 10000);
SELECT a.type, SUM(t.amount) FROM transactions t
JOIN account a ON t.acc_id = a.id GROUP BY a.type;

create database day9_q8;
use day9_q8;
CREATE TABLE item (id INT, name TEXT);
CREATE TABLE warehouse (id INT, name TEXT);
CREATE TABLE time (id INT, date DATE);
CREATE TABLE stock (id INT, item_id INT, wh_id INT, time_id INT, qty INT);
INSERT INTO item VALUES (1, 'Laptop');
INSERT INTO warehouse VALUES (1, 'WH-A');
INSERT INTO time VALUES (1, '2025-08-01');
INSERT INTO stock VALUES (1, 1, 1, 1, 50);
SELECT w.name, SUM(s.qty) FROM stock s
JOIN warehouse w ON s.wh_id = w.id GROUP BY w.name;

create database day9_q9;
use day9_q9;
CREATE TABLE user (id INT, name TEXT);
CREATE TABLE movie (id INT, title TEXT);
CREATE TABLE time (id INT, year INT);
CREATE TABLE ratings (id INT, user_id INT, movie_id INT, time_id INT, rating INT);
INSERT INTO user VALUES (1, 'Arjun');
INSERT INTO movie VALUES (1, 'Inception');
INSERT INTO time VALUES (1, 2025);
INSERT INTO ratings VALUES (1, 1, 1, 1, 5);
SELECT m.title, AVG(r.rating) FROM ratings r
JOIN movie m ON r.movie_id = m.id GROUP BY m.title;

create database day9_q10;
use day9_q10;
CREATE TABLE employee (id INT, name TEXT, dept TEXT);
CREATE TABLE project (id INT, name TEXT);
CREATE TABLE time (id INT, quarter TEXT);
CREATE TABLE performance (id INT, emp_id INT, proj_id INT, time_id INT, score INT);
INSERT INTO employee VALUES (1, 'Rohit', 'IT');
INSERT INTO project VALUES (1, 'ERP');
INSERT INTO time VALUES (1, 'Q1');
INSERT INTO performance VALUES (1, 1, 1, 1, 88);
SELECT e.name, AVG(p.score) FROM performance p
JOIN employee e ON p.emp_id = e.id GROUP BY e.name;

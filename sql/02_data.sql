BEGIN;
SET search_path=cinema,public;
INSERT INTO film(title,minutes,rating,genre) VALUES
 ('Северный ветер',100,'12+','Приключения'),('Море света',90,'6+','Анимация'),('Перрон',110,'16+','Драма');
INSERT INTO hall(name,capacity) VALUES ('Лазурный',6),('Янтарный',4);
INSERT INTO seat_type(name,factor) VALUES ('Стандарт',1),('VIP',1.50);
INSERT INTO seat(hall_id,row_no,num,type_id) VALUES
 (1,1,1,1),(1,1,2,1),(1,1,3,1),(1,2,1,2),(1,2,2,2),(1,2,3,2),
 (2,1,1,1),(2,1,2,1),(2,2,1,2),(2,2,2,2);
INSERT INTO tariff(name,base) VALUES ('День',300),('Вечер',500);
INSERT INTO viewer(full_name,email) VALUES ('Анна Лесная','anna@example.org'),('Пётр Морской','petr@example.org');
INSERT INTO employee(code,full_name,job) VALUES ('K01','Лев Мирный','cashier'),('A01','Ирина Полевая','admin');
INSERT INTO screening(film_id,hall_id,tariff_id,starts) VALUES
 (1,1,1,current_date+1+time '14:00'),(2,2,2,current_date+1+time '18:00'),
 (3,1,2,current_date+1+time '19:00'),(2,2,1,current_date+2+time '11:00');
INSERT INTO ticket(screening_id,seat_id,viewer_id,employee_id,state) VALUES
 (1,1,1,NULL,'sold'),(1,4,NULL,1,'sold'),(1,2,2,NULL,'held'),
 (1,3,1,NULL,'sold'),(2,7,2,1,'sold'),(2,10,1,NULL,'held'),(3,5,2,NULL,'sold');
UPDATE ticket SET state='returned' WHERE id=4;
UPDATE ticket SET state='sold' WHERE id=6;

-- Десять фильмов, сотрудников и зрителей. Залы и тарифы задаются по фактической потребности.
INSERT INTO film(title,minutes,rating,genre,description) VALUES
 ('Ключ',80,'6+','Комедия','Поиски пропавшего ключа'),('В пути',92,'12+','Драма',NULL),
 ('Облако',60,'0+','Анимация',NULL),('Океан',115,'12+','Приключения',NULL),
 ('Архив',108,'16+','Детектив',NULL),('Июнь',91,'6+','Комедия',NULL),('Луна',95,'12+','Фантастика',NULL);
INSERT INTO viewer(full_name,email,phone)
 SELECT 'Зритель '||i,'viewer'||i||'@example.org','test-'||i FROM generate_series(3,10) i;
INSERT INTO employee(code,full_name,job)
 SELECT 'K'||i,'Кассир '||i,'cashier' FROM generate_series(3,10) i;
INSERT INTO tariff(name,base) VALUES ('Бесплатный показ',0);
INSERT INTO screening(film_id,hall_id,tariff_id,starts)
 SELECT i-1,1,CASE WHEN i=5 THEN 3 ELSE 1+i%2 END,current_date+i+time '12:00'
 FROM generate_series(5,11) i ORDER BY i;
INSERT INTO screening(film_id,hall_id,tariff_id,starts,state) VALUES
 (1,1,1,current_date-2+time '10:00','finished'),(2,2,2,current_date+3+time '12:00','cancelled'),
 (1,1,1,now()-interval '10 minutes','running');
INSERT INTO ticket(screening_id,seat_id,viewer_id)
 SELECT i,j,i-1 FROM generate_series(5,11) i CROSS JOIN generate_series(1,2) j;
INSERT INTO ticket(screening_id,seat_id,viewer_id,state) VALUES(3,6,3,'held');
UPDATE ticket SET state='cancelled' WHERE screening_id=3 AND seat_id=6;
COMMIT;
ANALYZE cinema.ticket;
ANALYZE cinema.screening;

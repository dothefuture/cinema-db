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
COMMIT;

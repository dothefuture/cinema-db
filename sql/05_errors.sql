-- Запускать по одной команде в режиме автоподтверждения. Каждая должна вернуть ошибку.
SET search_path=cinema,public;
-- 1. PK / 23505
INSERT INTO hall OVERRIDING SYSTEM VALUE VALUES (1,'X',3);
-- 2. FK / 23503
INSERT INTO seat VALUES(default,99,1,1,1);
-- 3. UNIQUE / 23505
UPDATE viewer SET email='anna@example.org' WHERE id=2;
-- 4. minutes / 23514
INSERT INTO film VALUES(default,'X',0,'0+','X');
-- 5. capacity / 23514
INSERT INTO hall VALUES(default,'X',0);
-- 6. factor / 23514
UPDATE seat_type SET factor=0 WHERE id=1;
-- 7. row_no / 23514
INSERT INTO seat VALUES(default,99,0,1,1);
-- 8. num / 23514
INSERT INTO seat VALUES(default,99,1,0,1);
-- 9. base / 23514
UPDATE tariff SET base=-1 WHERE id=1;
-- 10. ends / 23514
UPDATE screening SET ends=starts WHERE id=4;
-- 11. screening.state / 23514
UPDATE screening SET state='x' WHERE id=4;
-- 12. job / 23514
UPDATE employee SET job='x' WHERE id=1;
-- 13. price / 23514
UPDATE ticket SET price=-1 WHERE id=1;
-- 14. ticket.state / 23514
UPDATE ticket SET state='x' WHERE id=1;
-- 15. Продажа / 23505
INSERT INTO ticket(screening_id,seat_id) VALUES(1,1);
-- 16. Бронь / 23505
INSERT INTO ticket(screening_id,seat_id) VALUES(1,2);
-- 17. Другой зал / P0001
INSERT INTO ticket(screening_id,seat_id) VALUES(1,7);
-- 18. Пересечение / 23P01
UPDATE screening SET starts=(SELECT starts FROM screening WHERE id=2) WHERE id=4;
-- 19. Фиксация цены / P0001
UPDATE ticket SET price=1 WHERE id=1;
-- 20. Отмена / P0001
INSERT INTO ticket(screening_id,seat_id) VALUES(13,7);
-- 21. Идёт показ / P0001
INSERT INTO ticket(screening_id,seat_id) VALUES(14,3);
-- 22. План зала / P0001
DELETE FROM seat WHERE id=6;
-- 23. Длительность / P0001
UPDATE film SET minutes=120 WHERE id=1;
-- 24. Вместимость / P0001
UPDATE hall SET capacity=7 WHERE id=1;
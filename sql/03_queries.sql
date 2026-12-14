SET search_path=cinema,public;
-- 1. Расписание на завтра
SELECT s.id,f.title,h.name,s.starts,s.ends,r.base FROM screening s
JOIN film f ON f.id=s.film_id JOIN hall h ON h.id=s.hall_id JOIN tariff r ON r.id=s.tariff_id
WHERE s.starts>=current_date+1 AND s.starts<current_date+2 AND s.state='planned' ORDER BY starts;
-- 2. Заполняемость в процентах
SELECT id,title,name,sold,capacity,occupancy FROM totals ORDER BY id;
-- 3. Выручка по сеансам в рублях
SELECT id,title,revenue FROM totals ORDER BY id;
-- 4. Свободные места и текущая цена
SELECT * FROM available WHERE screening_id=1 ORDER BY row_no,num;
-- 5. История покупок одного зрителя
SELECT t.id,f.title,a.row_no,a.num,t.price,t.state FROM ticket t
JOIN screening s ON s.id=t.screening_id JOIN film f ON f.id=s.film_id JOIN seat a ON a.id=t.seat_id
WHERE t.viewer_id=1 ORDER BY t.issued DESC,t.id DESC;
-- 6. Продажи по каналам
SELECT CASE WHEN employee_id IS NULL THEN 'Онлайн' ELSE 'Касса' END channel,
 count(*) tickets,sum(price) revenue FROM ticket WHERE state='sold' GROUP BY 1 ORDER BY 1;
-- 7. Сверка вместимости
SELECT h.name,h.capacity,count(a.id) actual FROM hall h LEFT JOIN seat a ON h.id=a.hall_id
GROUP BY h.id HAVING h.capacity<>count(a.id);
-- 8. Сумма по месяцам показов
SELECT date_trunc('month',s.starts)::date AS show_month,sum(t.revenue) FROM totals t
JOIN screening s ON t.id=s.id GROUP BY 1 ORDER BY 1;


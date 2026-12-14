BEGIN;
SET search_path=cinema,public;
CREATE FUNCTION pg_temp.reject(stmt text,expected text) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
 BEGIN EXECUTE stmt;
 EXCEPTION WHEN OTHERS THEN
  IF SQLSTATE=expected THEN RETURN 'OK '||SQLSTATE||' '||SQLERRM; END IF;
  RAISE;
 END;
 RAISE EXCEPTION 'Unexpected success %',stmt;
END $$;
SELECT pg_temp.reject(q,code) FROM (VALUES
 ('INSERT INTO hall(id,name,capacity) OVERRIDING SYSTEM VALUE VALUES (1,''X'',3)','23505'),
 ('INSERT INTO seat VALUES(default,99,1,1,1)','23503'),
 ('INSERT INTO tariff VALUES(default,''X'',-1)','23514'),
 ('INSERT INTO ticket(screening_id,seat_id) VALUES(1,1)','23505'),
 ('INSERT INTO ticket(screening_id,seat_id) VALUES(1,2)','23505'),
 ('INSERT INTO ticket(screening_id,seat_id) VALUES(1,7)','P0001'),
 ('INSERT INTO screening(film_id,hall_id,tariff_id,starts) SELECT 2,1,1,starts FROM screening WHERE id=1','23P01'),
 ('UPDATE ticket SET price=1 WHERE id=1','P0001')
) AS tests(q,code);
UPDATE screening SET state='cancelled' WHERE id=4;
SELECT pg_temp.reject('INSERT INTO ticket(screening_id,seat_id) VALUES(4,8)','P0001');
INSERT INTO screening(film_id,hall_id,tariff_id,starts) VALUES(1,1,1,now()-interval '2 days');
SELECT pg_temp.reject('INSERT INTO ticket(screening_id,seat_id) SELECT max(id),3 FROM screening','P0001');
DO $$
BEGIN
 IF NOT EXISTS(SELECT FROM totals WHERE id=1 AND occupancy=33.33 AND revenue=750)
 OR (SELECT count(*) FROM available WHERE screening_id=1)<>3
 OR NOT EXISTS(SELECT FROM totals WHERE id=4 AND revenue=0)
 THEN RAISE EXCEPTION 'Reports failed'; END IF;
 INSERT INTO ticket(screening_id,seat_id) VALUES(1,3);
 IF (SELECT revenue FROM totals WHERE id=1)<>1050 THEN RAISE EXCEPTION 'Resale failed'; END IF;
END $$;
ROLLBACK;

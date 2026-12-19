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
 ('INSERT INTO hall OVERRIDING SYSTEM VALUE VALUES (1,''X'',3)','23505'),
 ('INSERT INTO seat VALUES(default,99,1,1,1)','23503'),
 ('UPDATE viewer SET email=''anna@example.org'' WHERE id=2','23505'),
 ('INSERT INTO film VALUES(default,''X'',0,''0+'',''X'')','23514'),
 ('INSERT INTO hall VALUES(default,''X'',0)','23514'),
 ('UPDATE seat_type SET factor=0 WHERE id=1','23514'),
 ('INSERT INTO seat VALUES(default,99,0,1,1)','23514'),
 ('INSERT INTO seat VALUES(default,99,1,0,1)','23514'),
 ('UPDATE tariff SET base=-1 WHERE id=1','23514'),
 ('UPDATE screening SET ends=starts WHERE id=4','23514'),
 ('UPDATE screening SET state=''x'' WHERE id=4','23514'),
 ('UPDATE employee SET job=''x'' WHERE id=1','23514'),
 ('UPDATE ticket SET price=-1 WHERE id=1','23514'),
 ('UPDATE ticket SET state=''x'' WHERE id=1','23514'),
 ('INSERT INTO ticket(screening_id,seat_id) VALUES(1,1)','23505'),
 ('INSERT INTO ticket(screening_id,seat_id) VALUES(1,2)','23505'),
 ('INSERT INTO ticket(screening_id,seat_id) VALUES(1,7)','P0001'),
 ('UPDATE screening SET starts=(SELECT starts FROM screening WHERE id=2) WHERE id=4','23P01'),
 ('UPDATE ticket SET price=1 WHERE id=1','P0001'),
 ('INSERT INTO ticket(screening_id,seat_id) VALUES(13,7)','P0001'),
 ('INSERT INTO ticket(screening_id,seat_id) VALUES(14,3)','P0001'),
 ('DELETE FROM seat WHERE id=6','P0001'),
 ('UPDATE film SET minutes=120 WHERE id=1','P0001'),
 ('UPDATE hall SET capacity=7 WHERE id=1','P0001')
) AS tests(q,code);
DO $$
BEGIN
 IF NOT EXISTS(SELECT FROM ticket WHERE id=6 AND price=750)
 OR NOT EXISTS(SELECT FROM available WHERE screening_id=1 AND seat_id=3)
 OR NOT EXISTS(SELECT FROM screening WHERE id=1 AND ends-starts=interval '100 minutes')
 THEN RAISE EXCEPTION 'Price, return or duration mismatch'; END IF;
END $$;
UPDATE screening SET state='cancelled' WHERE id=4;
SELECT pg_temp.reject('INSERT INTO ticket(screening_id,seat_id) VALUES(4,8)','P0001');
INSERT INTO screening(film_id,hall_id,tariff_id,starts) VALUES(1,1,1,now()-interval '4 days');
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

BEGIN;
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE SCHEMA cinema;
SET search_path=cinema,public;
CREATE TABLE film (
 id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 title text NOT NULL, minutes smallint NOT NULL CHECK(minutes>0),
 rating text NOT NULL, genre text NOT NULL, description text
);
CREATE TABLE hall (
 id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 name text UNIQUE NOT NULL, capacity smallint NOT NULL CHECK(capacity>0)
);
CREATE TABLE seat_type (
 id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 name text UNIQUE NOT NULL, factor numeric(5,2) NOT NULL CHECK(factor>0)
);
CREATE TABLE seat (
 id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 hall_id int NOT NULL REFERENCES hall,
 row_no smallint NOT NULL CHECK(row_no>0), num smallint NOT NULL CHECK(num>0),
 type_id int NOT NULL REFERENCES seat_type,
 UNIQUE(hall_id,row_no,num)
);
CREATE TABLE tariff (
 id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 name text UNIQUE NOT NULL, base numeric(10,2) NOT NULL CHECK(base>=0)
);
CREATE TABLE screening (
 id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 film_id int NOT NULL REFERENCES film, hall_id int NOT NULL REFERENCES hall,
 tariff_id int NOT NULL REFERENCES tariff,
 starts timestamptz NOT NULL, ends timestamptz NOT NULL CHECK(ends>starts),
 state text NOT NULL DEFAULT 'planned' CHECK(state IN ('planned','running','finished','cancelled')),
 EXCLUDE USING gist (hall_id WITH =, tstzrange(starts,ends,'[)') WITH &&)
 WHERE (state<>'cancelled')
);
CREATE TABLE viewer (
 id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 full_name text NOT NULL, email text UNIQUE NOT NULL, phone text UNIQUE,
 registered date NOT NULL DEFAULT current_date
);
CREATE TABLE employee (
 id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 code text UNIQUE NOT NULL, full_name text NOT NULL,
 job text NOT NULL CHECK(job IN ('cashier','admin'))
);
CREATE TABLE ticket (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 screening_id int NOT NULL REFERENCES screening, seat_id int NOT NULL REFERENCES seat,
 viewer_id int REFERENCES viewer, employee_id int REFERENCES employee,
 price numeric(10,2) NOT NULL CHECK(price>=0),
 state text NOT NULL DEFAULT 'sold' CHECK(state IN ('held','sold','returned','cancelled')),
 issued timestamptz NOT NULL DEFAULT clock_timestamp()
) WITH (fillfactor=90);
CREATE UNIQUE INDEX one_active ON ticket(screening_id,seat_id) WHERE state IN ('held','sold');
CREATE INDEX sales ON ticket(screening_id) INCLUDE(price) WHERE state='sold';
CREATE INDEX schedule ON screening(starts);
CREATE INDEX history ON ticket(viewer_id,issued DESC) WHERE viewer_id IS NOT NULL;

CREATE FUNCTION plan_show() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='UPDATE' AND EXISTS(SELECT FROM ticket WHERE screening_id=OLD.id) THEN
  IF (NEW.hall_id,NEW.film_id,NEW.starts,NEW.ends) IS DISTINCT FROM
     (OLD.hall_id,OLD.film_id,OLD.starts,OLD.ends)
  THEN RAISE EXCEPTION 'Show already has tickets'; END IF;
  IF NEW.state='cancelled' AND EXISTS(SELECT FROM ticket WHERE screening_id=OLD.id AND state IN ('sold','held'))
  THEN RAISE EXCEPTION 'Return active tickets first'; END IF;
 ELSE
  NEW.ends:=NEW.starts+(SELECT minutes FROM film WHERE id=NEW.film_id)*interval '1 minute';
 END IF;
 IF (SELECT count(*) FROM seat WHERE hall_id=NEW.hall_id) <>
    (SELECT capacity FROM hall WHERE id=NEW.hall_id)
 THEN RAISE EXCEPTION 'Incomplete seat plan'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER validate_show BEFORE INSERT OR UPDATE ON screening FOR EACH ROW EXECUTE FUNCTION plan_show();

CREATE FUNCTION issue_ticket() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE s screening%ROWTYPE;
BEGIN
 IF TG_OP='UPDATE' THEN
  IF (NEW.id,NEW.screening_id,NEW.seat_id,NEW.price,NEW.issued) IS DISTINCT FROM
     (OLD.id,OLD.screening_id,OLD.seat_id,OLD.price,OLD.issued)
  THEN RAISE EXCEPTION 'Immutable ticket fields'; END IF;
  IF (OLD.state='sold' AND NEW.state='returned') OR
     (OLD.state='held' AND NEW.state='cancelled') THEN RETURN NEW; END IF;
  IF NOT (OLD.state='held' AND NEW.state='sold') THEN RAISE EXCEPTION 'Invalid transition'; END IF;
 ELSIF NEW.state NOT IN ('held','sold') THEN RAISE EXCEPTION 'Invalid initial status';
 END IF;
 SELECT * INTO STRICT s FROM screening WHERE id=NEW.screening_id FOR SHARE;
 IF s.state<>'planned' OR s.starts<=clock_timestamp() THEN RAISE EXCEPTION 'Sales closed'; END IF;
 SELECT round(t.base*k.factor,2) INTO NEW.price
 FROM seat a JOIN seat_type k ON a.type_id=k.id CROSS JOIN tariff t
 WHERE t.id=s.tariff_id AND a.id=NEW.seat_id AND a.hall_id=s.hall_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Wrong hall'; END IF;
 NEW.issued:=clock_timestamp();
 RETURN NEW;
END $$;
CREATE TRIGGER validate_ticket BEFORE INSERT OR UPDATE ON ticket FOR EACH ROW EXECUTE FUNCTION issue_ticket();

CREATE VIEW totals AS
 SELECT s.id,h.name,f.title,h.capacity,count(t.id) sold,
 round(count(t.id)*100.0/h.capacity,2) occupancy,
 coalesce(sum(t.price),0) revenue
 FROM screening s JOIN hall h ON h.id=s.hall_id JOIN film f ON f.id=s.film_id
 LEFT JOIN ticket t ON t.screening_id=s.id AND t.state='sold'
 GROUP BY s.id,h.id,f.id;
CREATE VIEW available AS
 SELECT s.id screening_id,a.id seat_id,a.row_no,a.num,k.name,
 round(k.factor*r.base,2) price
 FROM screening s JOIN seat a ON a.hall_id=s.hall_id
 JOIN seat_type k ON k.id=a.type_id JOIN tariff r ON r.id=s.tariff_id
 WHERE s.state='planned' AND s.starts>now() AND NOT EXISTS
 (SELECT FROM ticket t WHERE t.screening_id=s.id AND t.seat_id=a.id AND t.state IN ('held','sold'));
COMMIT;

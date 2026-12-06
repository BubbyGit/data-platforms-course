DROP TABLE IF EXISTS team04.team04_daily, team04.team04_taxi;

CREATE TABLE team04.team04_taxi (
    pickup_day DATE,
    pickup_zone_id INT,
    passenger_count NUMERIC,
    trip_distance NUMERIC,
    amount_cents INT,
    vendor_id SMALLINT,
    pickup_at TIMESTAMP,
    dropoff_at TIMESTAMP
)
DISTRIBUTED BY (pickup_zone_id);

INSERT INTO team04.team04_taxi SELECT * FROM team04.team04_ext;

CREATE TABLE team04.team04_daily AS
SELECT
    pickup_day AS day,
    count(*) AS trips,
    round(sum(amount_cents) / 100.0, 2) AS revenue,
    round(avg(trip_distance), 2) AS avg_distance
FROM team04.team04_taxi
GROUP BY pickup_day
DISTRIBUTED BY (day);

ANALYZE team04.team04_taxi;
ANALYZE team04.team04_daily;

DROP EXTERNAL TABLE team04.team04_ext;

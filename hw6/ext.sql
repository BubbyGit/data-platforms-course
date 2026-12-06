DROP EXTERNAL TABLE IF EXISTS team04.team04_ext;

CREATE READABLE EXTERNAL TABLE team04.team04_ext (
    pickup_day DATE,
    pickup_zone_id INT,
    passenger_count NUMERIC,
    trip_distance NUMERIC,
    amount_cents INT,
    vendor_id SMALLINT,
    pickup_at TIMESTAMP,
    dropoff_at TIMESTAMP
)
LOCATION (:'url')
FORMAT 'CSV' (HEADER);

SELECT count(*) FROM team04.team04_ext;

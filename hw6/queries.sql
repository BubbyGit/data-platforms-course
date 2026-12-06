SELECT
    coalesce(nullif(z.borough, ''), z.zone) AS borough,
    count(*) AS trips,
    round(sum(t.amount_cents) / 100.0) AS revenue,
    round(avg(t.trip_distance), 2) AS avg_distance
FROM team04.team04_taxi t
JOIN public.taxi_zones z ON z.location_id = t.pickup_zone_id
GROUP BY 1
ORDER BY trips DESC;

SELECT
    vendor_id,
    count(*) AS trips,
    round(avg(trip_distance), 2) AS avg_distance,
    round(avg(extract(epoch FROM dropoff_at - pickup_at) / 60), 1) AS avg_minutes,
    round(avg(amount_cents) / 100.0, 2) AS avg_check
FROM team04.team04_taxi
GROUP BY vendor_id
ORDER BY vendor_id;

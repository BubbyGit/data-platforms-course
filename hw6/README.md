# ДЗ 6. Cloudberry и gpfdist

кластер в этот раз готовый: cloudberry 2.2.0, координатор team-05-nn и два сегмента team-05-00 и team-05-01. делали командой, поэтому префикс у таблиц просто team04. подключаюсь тем же ключом, что и к нашей среде, psql там уже настроен
```
ssh team04@171.22.73.82
source /usr/cloudberry-db/cloudberry-env.sh && psql -h team-05-nn -U team04 -d idp
```

скрипты запускать на этой же машине (team-05-en), на ней крутится gpfdist на 8081 из `/srv/gpfdist`. адреса и имя файла лежат в `cluster.conf`. `load.sh` проверяет, что `current_user` это team04 и база idp, копирует `taxi_small.csv` в `/srv/gpfdist/team04/`, грузит и в конце запускает проверку
```
git clone https://github.com/BubbyGit/data-platforms-course.git && cd data-platforms-course/hw6 && ./load.sh
```

руками то же самое. `ext.sql` создает внешнюю таблицу `team04_ext` поверх gpfdist с `FORMAT 'CSV' (HEADER)` и считает строки, их должно быть столько же, сколько в файле без заголовка. `load.sql` создает `team04_taxi`, переливает в нее данные через `INSERT ... SELECT`, строит витрину `team04_daily` черезз `CREATE TABLE AS ... GROUP BY pickup_day` (поездки, выручка в долларах, средняя дистанция), делает `ANALYZE` по обеим таблицам и удаляет внешнюю. csv после этого удаляюю
```
cp /srv/gpfdist/taxi_small.csv /srv/gpfdist/team04/
psql -v url=gpfdist://team-05-en:8081/team04/taxi_small.csv -f ext.sql
psql -f load.sql && rm /srv/gpfdist/team04/taxi_small.csv
psql -f queries.sql
```

ключ дистрибуции `pickup_zone_id`. справочник `public.taxi_zones` распределен по `location_id`, это тоже int, поэтому join по зоне каждый сегмент делает у себя без пересылки данных, в explain нет ни redistribute, ни broadcast. зон в данных 226, так что строки ложатся ровно, перекос 1.2. `vendor_id` не подошел, у него всего два значения и всё могло уехать на один сегмент. `pickup_day` тоже, в файле по сути два дня.

в `queries.sql` два запроса. первый с join к `taxi_zones` считает поездки, выручку и среднюю дистанцию по районам: 85% поездок из манхэттена, но квинс при 13% поездок дает почти треть выручки, это аэропорты, средняя дистанция там 12.9 миль. второй сравнивает двух перевозчиков: второй возит 77% поездок, и поездки у него чуть длиннее и дороже.

в файле почти всё за 1 и 2 января, плюс 13 строк с кривыми датами вроде 2002 и 2009 года. выкидывать их не стал, чтобы сумма поездок в витрине сходилась с таблицей.

проверка через `./check.sh`. сырой csv весит 6898 kB, в базе таблица занимает 7744 kB и витрина 160 kB. вывод последнего запуска `load.sh`
```
psql - team04@idp
/srv/gpfdist/team04/taxi_small.csv - 100000 rows
team04_ext - 100000 rows
/srv/gpfdist/taxi_small.csv - 100000 rows, 6898 kB
team04_taxi - 100000 rows, 7744 kB
team04_daily - 6 days, 100000 trips, 160 kB
segments - 0: 45385, 1: 54615, skew 1.20
join with taxi_zones - 0 redistribute/broadcast motions
team04_ext - dropped
/srv/gpfdist/team04/taxi_small.csv - removed
    borough     | trips | revenue | avg_distance
----------------+-------+---------+--------------
 Manhattan      | 84717 | 1997917 |         2.80
 Queens         | 13464 |  935126 |        12.88
 Brooklyn       |  1087 |   35329 |         5.95
 Unknown        |   390 |   13281 |         3.90
 Bronx          |   191 |    8201 |         7.10
 Outside of NYC |   118 |   11372 |         1.60
 EWR            |    29 |    2804 |         0.59
 Staten Island  |     4 |     350 |         4.55
(8 rows)

 vendor_id | trips | avg_distance | avg_minutes | avg_check
-----------+-------+--------------+-------------+-----------
         1 | 22872 |         3.90 |        15.4 |     28.41
         2 | 77128 |         4.29 |        16.8 |     30.53
(2 rows)

    day     | trips |  revenue   | avg_distance
------------+-------+------------+--------------
 2002-12-31 |     2 |       0.00 |         0.63
 2009-01-01 |     1 |       9.40 |         0.46
 2023-12-31 |    10 |     224.62 |         2.60
 2024-01-01 | 70495 | 2142721.65 |         4.23
 2024-01-02 | 29491 |  861406.75 |         4.15
 2024-01-03 |     1 |      18.00 |         1.41
(6 rows)
```
удалить таблицы можно через `./cleanup.sh`

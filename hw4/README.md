# ДЗ 4. Spark на YARN

Spark 3.5.9 поставил на edge-ноду рядом с hive из hw3. 4.x не подошел, ему нужна java 17, а на кластере 11. драйвер работает на edge в client mode, executor'ы поднимает yarn на узлах кластера. к hdfs и yarn spark подключается через `HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop`, туда в hw3 уже скопированы конфиги с team-04-nn, а к metastore через `conf/hive-site.xml`.

запускать на edge-ноде после `hw3/deploy.sh`, данные те же, что hw3 загрузил в `/data/taxis`. в конце скрипт запускает джобу и проверку
```
cd data-platforms-course/hw4 && ./deploy.sh
```

руками то же самое. на edge комментирую `127.0.1.1` в `/etc/hosts`, как в hw1 на узлах, иначе драйвер слушает loopback и ApplicationMaster с узлов к нему не подключается. spark распаковываю в `/opt/spark`, в `/etc/profile.d/spark.sh` прописываю `SPARK_HOME`, `HADOOP_CONF_DIR` и `PATH`, в `/opt/spark/conf` кладу `conf/hive-site.xml` и `conf/spark-defaults.conf`. jar'ы spark заливаюю в hdfs в `/spark`, чтобы yarn не тащил их 340 мб при каждом запуске. `job.py` копирую в домашнюю папку `hadoop`, в `/home/team` у него доступа нет, и запускаю
```
sudo -iu hadoop hdfs dfs -mkdir -p /spark && sudo -iu hadoop hdfs dfs -put -f /opt/spark/jars/* /spark
sudo -iu hadoop spark-submit job.py hdfs://team-04-nn:9000/data/taxis taxi.daily
```

`job.py` создает SparkSession с `master("yarn")` и `enableHiveSupport()`, читает csv из hdfs с явной схемой, переводит время посадки в дату, считает длительность поездки и агрегирует по дню, цвету такси и району: число поездок и пассажиров, средние дистанцию и время, выручку и долю чаевых. результат пишется в orc черезз `partitionBy("pickup_date")` и `saveAsTable` в таблицу `taxi.daily`, одна партиция на день. hive 4 сам делает её внешней с `external.table.purge`, повторный запуск её перезаписывает.

проверка через `./check.sh`: показывает статус последнего spark-приложения в yarn, считает поездки и дни в csv на hdfs и через beeline читает `taxi.daily`. сумма поездок, дни и число партиций должны совпасть. руками
```
sudo -iu hadoop beeline -u jdbc:hive2://localhost:10000 -e "SHOW PARTITIONS taxi.daily; SELECT * FROM taxi.daily LIMIT 10"
```
интерактивно то же самое можно делать в `sudo -iu hadoop pyspark --master yarn`. удалить всё можно через `./cleanup.sh`, `taxi.trips` из hw3 при этом остается

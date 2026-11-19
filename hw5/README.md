# ДЗ 5. Prefect

взял prefect, а не airflow: ему не нужны отдельная база и веб-сервер, поток запускается обычным `python flow.py`. prefect 3.9.3 и onetl 0.17.1 стоят в venv `/opt/prefect` на edge-ноде. pyspark отдельно не ставил, в venv лежит `spark.pth` с путями до `/opt/spark/python`, так что версия та же, что у spark из hw4.

запускать на edge-ноде после `hw4/deploy.sh`, данные те же, что hw3 загрузил в `/data/taxis`. в конце скрипт запускает поток и проверку
```
cd data-platforms-course/hw5 && ./deploy.sh
```

руками то же самое. ставлю `python3-venv`, создаю venv и кладу в него пакеты и `spark.pth`. `flow.py` копирую в домашнюю папку `hadoop` и запускаю от него
```
sudo apt-get install -y python3-venv && sudo python3 -m venv /opt/prefect
sudo /opt/prefect/bin/pip install prefect==3.9.3 onetl==0.17.1
sudo -iu hadoop /opt/prefect/bin/python flow.py team-04-nn /data/taxis taxi.hourly
```

в потоке `taxi_hourly` пять задач, по одной на шаг из задания:
1. `start_spark` создает SparkSession с `master("yarn")` и `enableHiveSupport()`, драйвер на edge, executor'ы на узлах
2. `connect_hdfs` подключается к hdfs на team-04-nn через `SparkHDFS` из onetl и проверяет соединение
3. `extract` читает csv из `/data/taxis` с явной схемой
4. `transform` заменяет пустой район на Unknown, достаёт час из времени посадки, считает длительность поездки и агрегирует по району и часу: число поездок и пассажиров, средние дистанцию и время, выручку
5. `load` пишет результат в таблицу `taxi.hourly` в orc с партициями по району, повторный запуск её перезаписываетт

`NO_CACHE` у задач нужен, потому что prefect иначе пытается хешировать аргументы, а SparkSession и DataFrame не сериализуются. сервер prefect отдельно не поднимал, на время запуска он сам стартует временный на localhost.

проверка через `./check.sh`: показывает статус последнего spark-приложения в yarn, считает поездки и районы в csv на hdfs и через beeline читает `taxi.hourly`. сумма поездок и число партиций должны совпасть. историю запусков можно посмотретьь так
```
sudo -iu hadoop /opt/prefect/bin/prefect flow-run ls
```
повторно поток запускается через `./run.sh`, удалить всё можно через `./cleanup.sh`, таблицы из hw3 и hw4 при этом остаются

import sys

from onetl.connection import Hive, SparkHDFS
from onetl.db import DBWriter
from onetl.file import FileDFReader
from onetl.file.format import CSV
from prefect import flow, task
from prefect.cache_policies import NO_CACHE
from pyspark.sql import SparkSession, functions as F

SCHEMA = """
    pickup TIMESTAMP, dropoff TIMESTAMP, passengers INT, distance DOUBLE,
    fare DOUBLE, tip DOUBLE, tolls DOUBLE, total DOUBLE,
    color STRING, payment STRING, pickup_zone STRING, dropoff_zone STRING,
    pickup_borough STRING, dropoff_borough STRING
"""


@task(cache_policy=NO_CACHE)
def start_spark():
    return (
        SparkSession.builder.appName("taxi-hourly").master("yarn")
        .config("spark.ui.showConsoleProgress", "false")
        .enableHiveSupport().getOrCreate()
    )


@task(cache_policy=NO_CACHE)
def connect_hdfs(spark, namenode):
    return SparkHDFS(cluster=namenode, host=namenode, ipc_port=9000, spark=spark).check()


@task(cache_policy=NO_CACHE)
def extract(hdfs, source):
    schema = hdfs.spark.createDataFrame([], SCHEMA).schema
    return FileDFReader(connection=hdfs, format=CSV(), source_path=source, df_schema=schema).run()


@task(cache_policy=NO_CACHE)
def transform(trips):
    return (
        trips
        .na.fill("Unknown", ["pickup_borough"])
        .withColumn("hour", F.hour("pickup"))
        .withColumn("minutes", (F.unix_timestamp("dropoff") - F.unix_timestamp("pickup")) / 60)
        .groupBy("pickup_borough", "hour")
        .agg(
            F.count("*").cast("int").alias("trips"),
            F.sum("passengers").cast("int").alias("passengers"),
            F.round(F.avg("distance"), 2).alias("avg_distance"),
            F.round(F.avg("minutes"), 1).alias("avg_minutes"),
            F.round(F.sum("total"), 2).alias("revenue"),
        )
    )


@task(cache_policy=NO_CACHE)
def load(hourly, table, cluster):
    hive = Hive(cluster=cluster, spark=hourly.sparkSession).check()
    options = Hive.WriteOptions(if_exists="replace_entire_table", format="orc", partitionBy="pickup_borough")
    DBWriter(connection=hive, target=table, options=options).run(hourly.repartition("pickup_borough"))


@flow
def taxi_hourly(namenode, source, table):
    spark = start_spark()
    hdfs = connect_hdfs(spark, namenode)
    trips = extract(hdfs, source)
    hourly = transform(trips)
    load(hourly, table, namenode)
    spark.stop()


if __name__ == "__main__":
    taxi_hourly(*sys.argv[1:])

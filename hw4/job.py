import sys

from pyspark.sql import SparkSession, functions as F

SCHEMA = """
    pickup TIMESTAMP, dropoff TIMESTAMP, passengers INT, distance DOUBLE,
    fare DOUBLE, tip DOUBLE, tolls DOUBLE, total DOUBLE,
    color STRING, payment STRING, pickup_zone STRING, dropoff_zone STRING,
    pickup_borough STRING, dropoff_borough STRING
"""

source, table = sys.argv[1:]

spark = SparkSession.builder.appName("taxi-daily").master("yarn").enableHiveSupport().getOrCreate()

trips = spark.read.csv(source, schema=SCHEMA)

daily = (
    trips
    .withColumn("pickup_date", F.to_date("pickup"))
    .withColumn("minutes", (F.unix_timestamp("dropoff") - F.unix_timestamp("pickup")) / 60)
    .groupBy("pickup_date", "color", "pickup_borough")
    .agg(
        F.count("*").cast("int").alias("trips"),
        F.sum("passengers").cast("int").alias("passengers"),
        F.round(F.avg("distance"), 2).alias("avg_distance"),
        F.round(F.avg("minutes"), 1).alias("avg_minutes"),
        F.round(F.sum("total"), 2).alias("revenue"),
        F.round(F.sum("tip") / F.sum("fare"), 3).alias("tip_rate"),
    )
)

(
    daily.repartition("pickup_date")
    .write.mode("overwrite")
    .format("orc")
    .partitionBy("pickup_date")
    .saveAsTable(table)
)

spark.stop()

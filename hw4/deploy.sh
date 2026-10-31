#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"

RUNNING=$(on "$NAMENODE" "sudo -u $HADOOP_USER jps")
grep -qw ResourceManager <<< "$RUNNING" || { echo "no yarn - run ../hw2/deploy.sh" >&2; exit 1; }
systemctl is-active -q hive@metastore || { echo "no hive - run ../hw3/deploy.sh" >&2; exit 1; }
as_hadoop hdfs dfs -test -d "$DATA_DIR" || { echo "no $DATA_DIR - run ../hw3/load.sh" >&2; exit 1; }

sudo sed -i -E 's/^127\.0\.1\.1[[:space:]]/#&/' /etc/hosts

TARBALL="spark-$SPARK_VERSION-bin-hadoop3.tgz"
if [ ! -x "$SPARK_HOME/bin/spark-submit" ]; then
    if [ ! -f "/tmp/$TARBALL" ]; then
        wget -q --show-progress -O "/tmp/$TARBALL.part" "https://dlcdn.apache.org/spark/spark-$SPARK_VERSION/$TARBALL" \
            || wget -q --show-progress -O "/tmp/$TARBALL.part" "https://archive.apache.org/dist/spark/spark-$SPARK_VERSION/$TARBALL"
        mv "/tmp/$TARBALL.part" "/tmp/$TARBALL"
    fi
    sudo mkdir -p "$SPARK_HOME"
    sudo tar -xzf "/tmp/$TARBALL" -C "$SPARK_HOME" --strip-components=1
fi

sudo tee /etc/profile.d/spark.sh > /dev/null << EOF
export SPARK_HOME=$SPARK_HOME
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=\$PATH:\$SPARK_HOME/bin
EOF

sudo cp conf/hive-site.xml "$SPARK_HOME/conf/"
sed "s|__SPARK_JARS__|$SPARK_JARS|g" conf/spark-defaults.conf | sudo tee "$SPARK_HOME/conf/spark-defaults.conf" > /dev/null
sed 's/^rootLogger.level = info/rootLogger.level = warn/' "$SPARK_HOME/conf/log4j2.properties.template" \
    | sudo tee "$SPARK_HOME/conf/log4j2.properties" > /dev/null
sudo chown -R "$HADOOP_USER:$HADOOP_USER" "$SPARK_HOME"

as_hadoop hdfs dfs -mkdir -p "$SPARK_JARS"
as_hadoop hdfs dfs -put -f "$SPARK_HOME"/jars/* "$SPARK_JARS"

./run.sh
./check.sh

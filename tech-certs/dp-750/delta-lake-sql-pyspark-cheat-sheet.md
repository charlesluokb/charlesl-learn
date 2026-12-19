# Delta Lake SQL and PySpark cheat sheet

Dec 19, 2026 · @Charles L

## Conventions

Examples use Unity Catalog three-level names. Swap in your own catalog, schema, storage account and container.

| Placeholder | Meaning |
| --- | --- |
| `dev` | Catalog |
| `sales` | Schema |
| `dev.sales.orders` | Managed Delta table |
| `/Volumes/dev/sales/raw/` | Managed volume holding landing files |
| `abfss://container-name@azure-SA-name.dfs.core.windows.net/...` | ADLS Gen2 path covered by a UC external location |

In a Unity Catalog workspace, `default.my_table` resolves to the current catalog. Use full names to avoid surprises. A `LOCATION` path only works if an external location (with a storage credential) covers it.

## SQL: create tables

Managed tables are the default (UC owns the files). Add `LOCATION` to make an external table.

**Managed table with explicit schema**

```sql
CREATE TABLE IF NOT EXISTS dev.sales.orders (
  order_id    BIGINT NOT NULL,
  customer_id BIGINT,
  order_date  DATE,
  amount      DECIMAL(10,2),
  status      STRING COMMENT 'open, shipped, closed'
)
USING DELTA
CLUSTER BY (order_date)
COMMENT 'Silver orders'
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');
```

**External table over existing Delta files**

```sql
CREATE TABLE dev.sales.external_sales_table
USING DELTA
LOCATION 'abfss://container-name@azure-SA-name.dfs.core.windows.net/sales_data_delta';
```

**External table with a schema and partitioning**

```sql
CREATE TABLE dev.sales.events (
  event_id STRING, event_ts TIMESTAMP, event_date DATE
)
USING DELTA
PARTITIONED BY (event_date)
LOCATION 'abfss://container-name@azure-SA-name.dfs.core.windows.net/events';
```

**CTAS and replace**

```sql
CREATE TABLE dev.sales.orders_2026 AS
SELECT * FROM dev.sales.orders WHERE year(order_date) = 2026;

CREATE OR REPLACE TABLE dev.sales.daily_sales AS
SELECT order_date, SUM(amount) AS total_amount
FROM dev.sales.orders
GROUP BY order_date;
```

**Empty copy of a table’s structure**

```sql
CREATE TABLE dev.sales.orders_template LIKE dev.sales.orders;
```

**Clones**

```sql
-- Deep clone: copies data and metadata (independent copy)
CREATE TABLE dev.sales.orders_backup DEEP CLONE dev.sales.orders;

-- Shallow clone: copies metadata only, points at source files (fast, for testing)
CREATE TABLE dev.sales.orders_test SHALLOW CLONE dev.sales.orders;
```

**Views and materialized views**

```sql
CREATE OR REPLACE VIEW dev.sales.v_open_orders AS
SELECT * FROM dev.sales.orders WHERE status = 'open';

CREATE MATERIALIZED VIEW dev.sales.mv_daily_sales AS
SELECT order_date, SUM(amount) AS total_amount
FROM dev.sales.orders GROUP BY order_date;

REFRESH MATERIALIZED VIEW dev.sales.mv_daily_sales;
```

**Convert Parquet files to Delta in place**

```sql
CONVERT TO DELTA parquet.`abfss://container-name@azure-SA-name.dfs.core.windows.net/legacy_parquet`;
```

**Drop and recover**

```sql
DROP TABLE IF EXISTS dev.sales.orders_test;  -- managed: data removed; external: files kept
UNDROP TABLE dev.sales.orders_test;          -- managed UC tables, within the retention window
SHOW TABLES DROPPED IN dev.sales;
```

## SQL: inspect tables

| Command | Returns |
| --- | --- |
| `DESCRIBE TABLE t` | Columns and types |
| `DESCRIBE EXTENDED t` | Columns plus owner, type (MANAGED/EXTERNAL), location, properties |
| `DESCRIBE DETAIL t` | One row: format, location, `numFiles`, `sizeInBytes`, partition and clustering columns |
| `DESCRIBE HISTORY t` | Versions, timestamps, users, operations and metrics |
| `SHOW CREATE TABLE t` | DDL to recreate the table |
| `SHOW TBLPROPERTIES t` | Table properties |
| `SHOW COLUMNS IN t` | Column names |
| `SHOW TABLES IN dev.sales` | Tables in a schema |
| `SHOW PARTITIONS t` | Partition values (partitioned tables only) |

```sql
DESCRIBE EXTENDED dev.sales.external_sales_table;
DESCRIBE DETAIL dev.sales.orders;
DESCRIBE HISTORY dev.sales.orders LIMIT 10;
SHOW TABLES IN dev.sales LIKE 'ord*';

-- Session context
SELECT current_catalog(), current_schema(), current_user(), current_metastore();
USE CATALOG dev;
USE SCHEMA sales;
```

Information schema queries work across a catalog:

```sql
SELECT table_name, table_type, created
FROM dev.information_schema.tables
WHERE table_schema = 'sales';

SELECT column_name, data_type, comment
FROM dev.information_schema.columns
WHERE table_name = 'orders';
```

## SQL: load and modify data

**Insert and overwrite**

```sql
INSERT INTO dev.sales.orders VALUES (1, 100, '2026-12-01', 49.99, 'open');

INSERT INTO dev.sales.orders
SELECT * FROM dev.sales.orders_staging;

INSERT OVERWRITE dev.sales.daily_sales
SELECT order_date, SUM(amount) FROM dev.sales.orders GROUP BY order_date;

-- Overwrite only rows that match a predicate
INSERT INTO dev.sales.orders REPLACE WHERE order_date = '2026-12-01'
SELECT * FROM dev.sales.orders_staging WHERE order_date = '2026-12-01';
```

**Update and delete**

```sql
UPDATE dev.sales.orders SET status = 'closed' WHERE order_date < '2026-01-01';
DELETE FROM dev.sales.orders WHERE status = 'cancelled';
```

**MERGE (upsert)**

```sql
MERGE INTO dev.sales.orders AS t
USING dev.sales.orders_updates AS s
  ON t.order_id = s.order_id
WHEN MATCHED AND s.op = 'DELETE' THEN DELETE
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *
WHEN NOT MATCHED BY SOURCE THEN DELETE;  -- optional: remove rows missing from source
```

**SCD Type 2 pattern with MERGE**

```sql
MERGE INTO dev.sales.dim_customer AS t
USING (
  SELECT s.customer_id AS merge_key, s.* FROM dev.sales.customer_updates s
  UNION ALL
  SELECT NULL AS merge_key, s.* FROM dev.sales.customer_updates s
  JOIN dev.sales.dim_customer d
    ON s.customer_id = d.customer_id AND d.is_current AND s.address <> d.address
) AS u
ON t.customer_id = u.merge_key AND t.is_current
WHEN MATCHED AND t.address <> u.address THEN
  UPDATE SET is_current = false, end_date = current_date()
WHEN NOT MATCHED THEN
  INSERT (customer_id, address, is_current, start_date, end_date)
  VALUES (u.customer_id, u.address, true, current_date(), NULL);
```

**COPY INTO (idempotent batch file load)**

```sql
CREATE TABLE IF NOT EXISTS dev.sales.bronze_orders;  -- schemaless target is allowed

COPY INTO dev.sales.bronze_orders
FROM '/Volumes/dev/sales/raw/orders/'
FILEFORMAT = CSV
FORMAT_OPTIONS ('header' = 'true', 'inferSchema' = 'true')
COPY_OPTIONS ('mergeSchema' = 'true');

COPY INTO dev.sales.bronze_events
FROM 'abfss://container-name@azure-SA-name.dfs.core.windows.net/events/'
FILEFORMAT = JSON
FORMAT_OPTIONS ('multiLine' = 'true');
```

**Query files directly**

```sql
SELECT * FROM read_files(
  '/Volumes/dev/sales/raw/orders/',
  format => 'csv', header => true, inferSchema => true
);

CREATE TABLE dev.sales.bronze_customers AS
SELECT *, _metadata.file_path AS source_file
FROM read_files('/Volumes/dev/sales/raw/customers/', format => 'json');

SELECT * FROM json.`/Volumes/dev/sales/raw/customers/`;  -- path-based shortcut
```

## SQL: schema, constraints, properties and governance

**Columns**

```sql
ALTER TABLE dev.sales.orders ADD COLUMNS (channel STRING COMMENT 'web or store');
ALTER TABLE dev.sales.orders ALTER COLUMN amount COMMENT 'Gross amount in GBP';
ALTER TABLE dev.sales.orders ALTER COLUMN customer_id SET NOT NULL;

-- Rename or drop columns needs column mapping
ALTER TABLE dev.sales.orders SET TBLPROPERTIES ('delta.columnMapping.mode' = 'name');
ALTER TABLE dev.sales.orders RENAME COLUMN channel TO sales_channel;
ALTER TABLE dev.sales.orders DROP COLUMN sales_channel;

ALTER TABLE dev.sales.orders RENAME TO dev.sales.orders_silver;
```

**Constraints**

```sql
ALTER TABLE dev.sales.orders ADD CONSTRAINT positive_amount CHECK (amount > 0);
ALTER TABLE dev.sales.orders DROP CONSTRAINT positive_amount;

-- Informational only (not enforced) in Unity Catalog
ALTER TABLE dev.sales.orders ADD CONSTRAINT pk_orders PRIMARY KEY (order_id);
```

**Comments and tags**

```sql
COMMENT ON TABLE dev.sales.orders IS 'Cleaned orders, one row per order';
ALTER TABLE dev.sales.orders SET TAGS ('domain' = 'sales', 'tier' = 'silver');
ALTER TABLE dev.sales.orders ALTER COLUMN customer_id SET TAGS ('pii' = 'id');
```

**Table properties**

```sql
ALTER TABLE dev.sales.orders SET TBLPROPERTIES (
  'delta.enableChangeDataFeed'     = 'true',
  'delta.enableDeletionVectors'    = 'true',
  'delta.autoOptimize.optimizeWrite' = 'true',
  'delta.autoOptimize.autoCompact'   = 'true',
  'delta.logRetentionDuration'     = 'interval 30 days',
  'delta.deletedFileRetentionDuration' = 'interval 7 days'
);
ALTER TABLE dev.sales.orders UNSET TBLPROPERTIES ('delta.autoOptimize.autoCompact');
```

**Row filters and column masks**

```sql
CREATE OR REPLACE FUNCTION dev.sales.uk_only(region STRING)
RETURN is_account_group_member('admins') OR region = 'UK';
ALTER TABLE dev.sales.customers SET ROW FILTER dev.sales.uk_only ON (region);

CREATE OR REPLACE FUNCTION dev.sales.mask_email(email STRING)
RETURN CASE WHEN is_account_group_member('pii_readers') THEN email ELSE '***' END;
ALTER TABLE dev.sales.customers ALTER COLUMN email SET MASK dev.sales.mask_email;

ALTER TABLE dev.sales.customers DROP ROW FILTER;
ALTER TABLE dev.sales.customers ALTER COLUMN email DROP MASK;
```

## SQL: time travel, CDF and maintenance

**Time travel and restore**

```sql
SELECT * FROM dev.sales.orders VERSION AS OF 5;
SELECT * FROM dev.sales.orders TIMESTAMP AS OF '2026-12-01T09:00:00';
SELECT * FROM dev.sales.orders@v5;  -- shorthand

RESTORE TABLE dev.sales.orders TO VERSION AS OF 5;
RESTORE TABLE dev.sales.orders TO TIMESTAMP AS OF '2026-12-01';
```

**Change Data Feed** (needs `delta.enableChangeDataFeed = true`)

```sql
SELECT * FROM table_changes('dev.sales.orders', 5);           -- from version 5
SELECT * FROM table_changes('dev.sales.orders', 5, 8);        -- versions 5 to 8
SELECT * FROM table_changes('dev.sales.orders', '2026-12-01');
-- Extra columns: _change_type, _commit_version, _commit_timestamp
```

**Layout and compaction**

```sql
OPTIMIZE dev.sales.orders;                          -- compact small files
OPTIMIZE dev.sales.events ZORDER BY (customer_id); -- Z-order (not with liquid clustering)
OPTIMIZE dev.sales.events WHERE event_date >= '2026-12-01';  -- partition filter only

ALTER TABLE dev.sales.orders CLUSTER BY (order_date, customer_id);  -- liquid clustering
ALTER TABLE dev.sales.orders CLUSTER BY AUTO;
ALTER TABLE dev.sales.orders CLUSTER BY NONE;
OPTIMIZE dev.sales.orders FULL;  -- recluster all data
```

**Clean up old files**

```sql
VACUUM dev.sales.orders DRY RUN;              -- list files that would be deleted
VACUUM dev.sales.orders;                      -- default retention: 7 days
VACUUM dev.sales.orders RETAIN 240 HOURS;     -- 10 days
```

VACUUM below 168 hours is blocked unless `spark.databricks.delta.retentionDurationCheck.enabled` is `false`; it also breaks time travel to older versions.

**Statistics**

```sql
ANALYZE TABLE dev.sales.orders COMPUTE STATISTICS FOR ALL COLUMNS;
ANALYZE TABLE dev.sales.orders COMPUTE DELTA STATISTICS;
```

## SQL: Unity Catalog objects and permissions

**Catalogs, schemas and volumes**

```sql
CREATE CATALOG IF NOT EXISTS dev
  MANAGED LOCATION 'abfss://container-name@azure-SA-name.dfs.core.windows.net/dev'
  COMMENT 'Development catalog';

CREATE SCHEMA IF NOT EXISTS dev.sales COMMENT 'Sales domain';

CREATE VOLUME IF NOT EXISTS dev.sales.raw COMMENT 'Landing files';  -- managed

CREATE EXTERNAL VOLUME dev.sales.landing
  LOCATION 'abfss://container-name@azure-SA-name.dfs.core.windows.net/landing';

SHOW CATALOGS;
SHOW SCHEMAS IN dev;
SHOW VOLUMES IN dev.sales;
LIST '/Volumes/dev/sales/raw/';

DROP SCHEMA dev.sales_old CASCADE;
```

**Storage credentials and external locations**

```sql
-- Storage credential is usually created in Catalog Explorer from an Access Connector
CREATE EXTERNAL LOCATION IF NOT EXISTS sales_landing
  URL 'abfss://container-name@azure-SA-name.dfs.core.windows.net/'
  WITH (STORAGE CREDENTIAL sales_cred);

SHOW EXTERNAL LOCATIONS;
DESCRIBE EXTERNAL LOCATION sales_landing;
```

**Foreign catalog (Lakehouse Federation)**

```sql
CREATE CONNECTION sqlserver_conn TYPE sqlserver
OPTIONS (
  host 'myserver.database.windows.net', port '1433',
  user secret('kv-scope', 'sql-user'), password secret('kv-scope', 'sql-pass')
);

CREATE FOREIGN CATALOG erp USING CONNECTION sqlserver_conn OPTIONS (database 'erp_db');
```

**Permissions**

```sql
GRANT USE CATALOG ON CATALOG dev TO `data-engineers`;
GRANT USE SCHEMA, CREATE TABLE ON SCHEMA dev.sales TO `data-engineers`;
GRANT SELECT ON TABLE dev.sales.orders TO `analysts`;
GRANT READ VOLUME, WRITE VOLUME ON VOLUME dev.sales.raw TO `data-engineers`;
GRANT READ FILES ON EXTERNAL LOCATION sales_landing TO `data-engineers`;

REVOKE SELECT ON TABLE dev.sales.orders FROM `analysts`;
SHOW GRANTS ON TABLE dev.sales.orders;
ALTER TABLE dev.sales.orders OWNER TO `data-platform-admins`;
```

**Delta Sharing**

```sql
CREATE SHARE sales_share;
ALTER SHARE sales_share ADD TABLE dev.sales.daily_sales;
CREATE RECIPIENT partner_a;  -- open sharing; add USING ID for Databricks-to-Databricks
GRANT SELECT ON SHARE sales_share TO RECIPIENT partner_a;
```

## PySpark: catalog context, schemas and volumes

In Databricks notebooks `spark`, `dbutils` and `display` already exist.

**Current catalog and schema**

```python
spark.catalog.currentCatalog()          # e.g. 'dev'
spark.catalog.currentDatabase()         # current schema, e.g. 'default'
spark.sql("SELECT current_catalog(), current_schema(), current_user()").show()

spark.catalog.setCurrentCatalog("dev")
spark.catalog.setCurrentDatabase("sales")
# or: spark.sql("USE CATALOG dev"); spark.sql("USE SCHEMA sales")
```

**List objects**

```python
spark.catalog.listCatalogs()
spark.catalog.listDatabases()                 # schemas in current catalog
spark.catalog.listTables("dev.sales")
spark.catalog.listColumns("dev.sales.orders")
spark.catalog.tableExists("dev.sales.orders")  # True / False

display(spark.sql("SHOW SCHEMAS IN dev"))
```

**Create a schema**

```python
catalog, schema = "dev", "sales"
spark.sql(f"CREATE SCHEMA IF NOT EXISTS {catalog}.{schema} COMMENT 'Sales domain'")
```

**Create a volume** (no native PySpark API, so use SQL or the Databricks SDK)

```python
spark.sql("CREATE VOLUME IF NOT EXISTS dev.sales.raw")

# Databricks SDK alternative
from databricks.sdk import WorkspaceClient
from databricks.sdk.service.catalog import VolumeType

w = WorkspaceClient()
w.volumes.create(catalog_name="dev", schema_name="sales",
                 name="raw", volume_type=VolumeType.MANAGED)
```

**Work with files in a volume**

```python
dbutils.fs.mkdirs("/Volumes/dev/sales/raw/orders")
display(dbutils.fs.ls("/Volumes/dev/sales/raw/"))
dbutils.fs.cp("abfss://container-name@azure-SA-name.dfs.core.windows.net/in/orders.csv",
              "/Volumes/dev/sales/raw/orders/orders.csv")
dbutils.fs.rm("/Volumes/dev/sales/raw/tmp", recurse=True)
```

**Secrets**

```python
dbutils.secrets.listScopes()
key = dbutils.secrets.get(scope="kv-scope", key="storage-key")  # value is redacted in output
```

## PySpark: read schemas and files, profile and clean

**Read a table and its schema**

```python
df = spark.read.table("dev.sales.orders")   # or spark.table(...)

df.printSchema()        # tree view
df.schema               # StructType object
df.schema.simpleString()
df.schema.json()        # save/reuse a schema
df.dtypes               # [('order_id', 'bigint'), ...]
df.columns
```

**Read CSV**

```python
df_csv = (spark.read
    .format("csv")
    .option("header", "true")
    .option("inferSchema", "true")
    .option("delimiter", ",")
    .load("/Volumes/dev/sales/raw/orders/"))
```

**Read CSV with an explicit schema** (faster and safer than inference)

```python
from pyspark.sql.types import StructType, StructField, LongType, DateType, DecimalType, StringType

orders_schema = StructType([
    StructField("order_id",    LongType(),        False),
    StructField("customer_id", LongType(),        True),
    StructField("order_date",  DateType(),        True),
    StructField("amount",      DecimalType(10,2), True),
    StructField("status",      StringType(),      True),
])

df_csv = (spark.read.schema(orders_schema)
    .option("header", "true")
    .option("mode", "PERMISSIVE")                  # or DROPMALFORMED, FAILFAST
    .option("columnNameOfCorruptRecord", "_corrupt")
    .csv("/Volumes/dev/sales/raw/orders/"))

# DDL-string schema also works
df_csv = spark.read.schema("order_id BIGINT, amount DECIMAL(10,2)").csv("/Volumes/dev/sales/raw/orders/", header=True)
```

**Read JSON**

```python
df_json = (spark.read
    .option("multiLine", "true")      # for pretty-printed or array JSON
    .json("/Volumes/dev/sales/raw/customers/"))

# Flatten nested fields and arrays
from pyspark.sql import functions as F
flat = (df_json
    .select("customer_id", F.col("address.city").alias("city"),
            F.explode("orders").alias("order")))
```

**Other formats and source metadata**

```python
spark.read.parquet("abfss://container-name@azure-SA-name.dfs.core.windows.net/legacy/")
spark.read.format("delta").load("abfss://container-name@azure-SA-name.dfs.core.windows.net/sales_data_delta")

df_csv = df_csv.select("*", F.col("_metadata.file_path").alias("source_file"),
                       F.current_timestamp().alias("ingested_at"))
```

**Profile**

```python
df.count()
df.describe().show()              # count, mean, stddev, min, max
df.summary().show()               # adds percentiles
dbutils.data.summarize(df)        # rich profile in notebook
df.select([F.sum(F.col(c).isNull().cast("int")).alias(c) for c in df.columns]).show()  # nulls per column
df.groupBy("status").count().show()
```

**Clean and transform**

```python
clean = (df_csv
    .dropDuplicates(["order_id"])
    .na.drop(subset=["order_id"])
    .fillna({"status": "unknown"})
    .withColumn("amount", F.col("amount").cast("decimal(10,2)"))
    .withColumn("order_date", F.to_date("order_date", "yyyy-MM-dd"))
    .filter(F.col("amount") > 0)
    .withColumnRenamed("status", "order_status"))

# Keep latest record per key
from pyspark.sql.window import Window
w = Window.partitionBy("order_id").orderBy(F.col("ingested_at").desc())
latest = df_csv.withColumn("rn", F.row_number().over(w)).filter("rn = 1").drop("rn")

# Joins, set operations, aggregations, pivot
joined = clean.join(spark.table("dev.sales.customers"), "customer_id", "left")
all_rows = df_a.unionByName(df_b, allowMissingColumns=True)
only_a  = df_a.exceptAll(df_b); both = df_a.intersect(df_b)
daily   = clean.groupBy("order_date").agg(F.sum("amount").alias("total"), F.countDistinct("customer_id").alias("customers"))
pivoted = clean.groupBy("order_date").pivot("order_status").sum("amount")
```

## PySpark: write Delta tables and the DeltaTable API

**Save a DataFrame as a managed Delta table**

```python
(clean.write
    .format("delta")              # default in Databricks, shown for clarity
    .mode("overwrite")            # append | overwrite | error | ignore
    .option("overwriteSchema", "true")
    .saveAsTable("dev.sales.orders"))

# Append with schema evolution (new columns allowed)
clean.write.mode("append").option("mergeSchema", "true").saveAsTable("dev.sales.orders")

# Partitioned table
clean.write.mode("overwrite").partitionBy("order_date").saveAsTable("dev.sales.orders_by_day")

# Overwrite only matching rows
(clean.filter("order_date = '2026-12-01'").write.mode("overwrite")
    .option("replaceWhere", "order_date = '2026-12-01'")
    .saveAsTable("dev.sales.orders"))
```

**Save as an external Delta table**

```python
(clean.write.format("delta").mode("overwrite")
    .option("path", "abfss://container-name@azure-SA-name.dfs.core.windows.net/sales_data_delta")
    .saveAsTable("dev.sales.external_sales_table"))

# Path only (no table registered)
clean.write.format("delta").mode("overwrite").save("abfss://container-name@azure-SA-name.dfs.core.windows.net/sales_data_delta")
```

**CSV/JSON to Delta, end to end**

```python
(spark.read.option("header", "true").option("inferSchema", "true")
    .csv("/Volumes/dev/sales/raw/orders/")
    .write.mode("overwrite").saveAsTable("dev.sales.bronze_orders"))

(spark.read.option("multiLine", "true").json("/Volumes/dev/sales/raw/customers/")
    .write.mode("overwrite").saveAsTable("dev.sales.bronze_customers"))
```

**Time travel reads**

```python
spark.read.option("versionAsOf", 5).table("dev.sales.orders")
spark.read.option("timestampAsOf", "2026-12-01").table("dev.sales.orders")
```

**DeltaTable API**

```python
from delta.tables import DeltaTable

dt = DeltaTable.forName(spark, "dev.sales.orders")
# dt = DeltaTable.forPath(spark, "abfss://...")

display(dt.history(10))
display(dt.detail())
DeltaTable.isDeltaTable(spark, "abfss://container-name@azure-SA-name.dfs.core.windows.net/sales_data_delta")

# Upsert
updates = spark.table("dev.sales.orders_updates")
(dt.alias("t")
   .merge(updates.alias("s"), "t.order_id = s.order_id")
   .whenMatchedDelete(condition="s.op = 'DELETE'")
   .whenMatchedUpdateAll()
   .whenNotMatchedInsertAll()
   .execute())

# Update, delete
dt.update(condition="order_date < '2026-01-01'", set={"status": "'closed'"})
dt.delete("status = 'cancelled'")

# Maintenance
dt.optimize().executeCompaction()
dt.optimize().executeZOrderBy("customer_id")
dt.vacuum(168)                 # retention in hours
dt.restoreToVersion(5)
# dt.restoreToTimestamp("2026-12-01")

# Build a table with the builder API
(DeltaTable.createIfNotExists(spark)
   .tableName("dev.sales.orders_new")
   .addColumn("order_id", "BIGINT", nullable=False)
   .addColumn("amount", "DECIMAL(10,2)")
   .clusterBy("order_id")
   .property("delta.enableChangeDataFeed", "true")
   .execute())
```

## PySpark: streaming with Auto Loader and reading CDF

**Auto Loader: files in a volume to a Bronze table**

```python
base = "/Volumes/dev/sales/raw"
chk  = "/Volumes/dev/sales/checkpoints"

(spark.readStream
    .format("cloudFiles")
    .option("cloudFiles.format", "json")                # csv, parquet, avro, text...
    .option("cloudFiles.schemaLocation", f"{chk}/orders_schema")
    .option("cloudFiles.inferColumnTypes", "true")
    .option("cloudFiles.schemaEvolutionMode", "addNewColumns")  # rescue | failOnNewColumns | none
    .load(f"{base}/orders/")
    .withColumn("source_file", F.col("_metadata.file_path"))
  .writeStream
    .option("checkpointLocation", f"{chk}/orders")
    .option("mergeSchema", "true")
    .trigger(availableNow=True)          # process everything new, then stop
    # .trigger(processingTime="1 minute")  # continuous micro-batches
    .toTable("dev.sales.bronze_orders"))
```

**Stream from one Delta table to another**

```python
(spark.readStream.table("dev.sales.bronze_orders")
    .filter("amount > 0")
  .writeStream
    .option("checkpointLocation", f"{chk}/silver_orders")
    .outputMode("append")
    .trigger(availableNow=True)
    .toTable("dev.sales.silver_orders"))
```

**Upsert each micro-batch with foreachBatch**

```python
def upsert_batch(batch_df, batch_id):
    (DeltaTable.forName(spark, "dev.sales.orders").alias("t")
        .merge(batch_df.dropDuplicates(["order_id"]).alias("s"), "t.order_id = s.order_id")
        .whenMatchedUpdateAll().whenNotMatchedInsertAll().execute())

(spark.readStream.table("dev.sales.bronze_orders")
    .writeStream.foreachBatch(upsert_batch)
    .option("checkpointLocation", f"{chk}/orders_upsert")
    .trigger(availableNow=True).start())
```

**Read Change Data Feed**

```python
# Batch
changes = (spark.read.option("readChangeFeed", "true")
    .option("startingVersion", 5)
    .table("dev.sales.orders"))

# Streaming
cdf_stream = (spark.readStream.option("readChangeFeed", "true")
    .option("startingVersion", 5)
    .table("dev.sales.orders"))
```

**Event Hubs via the Kafka endpoint**

```python
eh_ns   = "my-eh-namespace"
eh_conn = dbutils.secrets.get("kv-scope", "eventhub-conn-string")

raw = (spark.readStream.format("kafka")
    .option("kafka.bootstrap.servers", f"{eh_ns}.servicebus.windows.net:9093")
    .option("subscribe", "orders")
    .option("kafka.security.protocol", "SASL_SSL")
    .option("kafka.sasl.mechanism", "PLAIN")
    .option("kafka.sasl.jaas.config",
            f'kafkashaded.org.apache.kafka.common.security.plain.PlainLoginModule required '
            f'username="$ConnectionString" password="{eh_conn}";')
    .load()
    .select(F.col("value").cast("string").alias("body"), "timestamp"))
```

**Manage running streams**

```python
q = spark.streams.active          # list running queries
# query.status, query.lastProgress, query.stop(), query.awaitTermination()
```

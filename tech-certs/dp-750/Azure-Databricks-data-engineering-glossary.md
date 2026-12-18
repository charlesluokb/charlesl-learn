# DP-750 Azure Databricks data engineering glossary

Dec 18, 2026 · @Charles L

## How this glossary is organised

Terms are grouped by the four DP-750 skill areas in Microsoft’s study guide (skills measured as of 11 March 2026), with a core-concepts section first. Prepare and process data and Deploy and maintain pipelines carry the most weight, so their sections are the largest.

| Skill area | Exam weight |
| --- | --- |
| 1. Set up and configure an Azure Databricks environment | 15–20% |
| 2. Secure and govern Unity Catalog objects | 15–20% |
| 3. Prepare and process data | 30–35% |
| 4. Deploy and maintain data pipelines and workloads | 30–35% |

Naming note: the exam uses current product names. Delta Live Tables (DLT) is now **Lakeflow Spark Declarative Pipelines**, and Databricks Workflows is now **Lakeflow Jobs**. Older study material may use the old names.

## Core lakehouse concepts

These underpin every skill area; expect them inside scenario questions rather than as standalone definitions.

| Term | Meaning |
| --- | --- |
| Lakehouse | Architecture that combines a data lake’s cheap, open file storage with warehouse features (ACID transactions, schema, governance, SQL performance). |
| Data lake | Storage of raw files in any format (e.g. ADLS Gen2), cheap and flexible but with no transactions or schema enforcement by itself. |
| Data warehouse | Structured, schema-on-write store optimised for SQL analytics and BI. |
| Medallion architecture | Layered design: **Bronze** (raw, as ingested), **Silver** (cleaned, conformed, deduplicated), **Gold** (business-level aggregates and models for reporting). |
| Delta Lake | Open table format on Parquet files plus a transaction log (`_delta_log`), giving ACID transactions, schema enforcement, time travel, MERGE and streaming support. Default table format in Databricks. |
| Transaction log (`_delta_log`) | JSON commit files plus periodic Parquet checkpoints that record every change to a Delta table; the source of truth for table state. |
| ACID | Atomicity, Consistency, Isolation, Durability: guarantees that concurrent reads and writes see consistent data. |
| Time travel | Querying an earlier version of a Delta table with `VERSION AS OF` or `TIMESTAMP AS OF`; limited by log and file retention. |
| `DESCRIBE HISTORY` | Shows a Delta table’s versions, operations, users and timestamps. |
| `RESTORE` | Rolls a Delta table back to an earlier version or timestamp. |
| Apache Spark | Distributed processing engine behind Databricks; runs work across a driver and worker nodes. |
| Driver / worker (executor) | The driver plans the job and coordinates; workers run executors that process data partitions in parallel. |
| DataFrame | Distributed, table-like collection of rows with a schema; the main API in PySpark and Spark SQL. |
| Lazy evaluation | Transformations only build a plan; nothing runs until an action (e.g. `count`, `write`, `display`). |
| Transformation vs action | Transformations (`filter`, `select`, `join`) return a new DataFrame; actions trigger execution and return or write results. |
| Narrow vs wide transformation | Narrow needs no data movement between partitions (`filter`); wide needs a shuffle (`groupBy`, `join`). |
| Notebook | Interactive document of Python, SQL, Scala or R cells; used for development and as job tasks. |
| Workspace | The Azure Databricks environment where users, notebooks, compute and jobs live; attached to a Unity Catalog metastore. |
| Control plane vs compute plane | Control plane (Databricks-managed) hosts the UI, jobs scheduler and metadata; compute plane runs clusters, either serverless (in Databricks’ account) or classic (in your Azure subscription). |

## Domain 1: Environment and compute (15–20%)

Questions here test choosing the right compute for a workload and building the Unity Catalog object hierarchy.

### Compute

| Term | Meaning |
| --- | --- |
| All-purpose (interactive) compute | Cluster created manually for notebooks and exploration; can be shared and restarted; costs more per DBU than job compute. |
| Job compute | Cluster created when a job run starts and terminated when it ends; cheapest choice for scheduled production workloads. |
| Serverless compute | Compute that Databricks provisions and manages, starting in seconds with no node configuration; available for notebooks, jobs, pipelines and SQL. |
| SQL warehouse | Compute for SQL queries, dashboards and BI tools. Types: serverless, pro and classic. |
| Classic compute | Clusters whose VMs run in your own Azure subscription/VNet, configured by you. |
| Access mode | How a cluster isolates users. **Standard** (formerly shared): many users, Unity Catalog enforced, language isolation. **Dedicated** (formerly single user): one user or group; needed for some workloads such as ML runtimes or RDD APIs. |
| Databricks Runtime (DBR) | The versioned image (Spark version plus libraries) a cluster runs. **LTS** versions get long-term support; **ML** runtimes add machine learning libraries. |
| Photon | Native vectorised query engine that speeds up SQL and DataFrame work; billed at a higher DBU rate. |
| Autoscaling | Cluster adds or removes workers between a minimum and maximum based on load. |
| Auto termination | Cluster shuts down after a set number of idle minutes to save cost. |
| Node type / VM size | Azure VM SKU for driver and workers (memory-, compute- or storage-optimised, or GPU). |
| Instance pool | Set of idle, ready VMs that clusters draw from to cut start-up time. |
| Cluster policy (compute policy) | Admin-defined rules that limit or fix cluster settings (size, runtime, tags) for users and control cost. |
| DBU (Databricks Unit) | Unit of processing capacity used for billing; rate depends on compute type and tier. |
| Libraries | Packages (PyPI, Maven, wheel, JAR) installed on a cluster, either cluster-scoped or notebook-scoped (`%pip install`). |
| Compute permissions | `CAN ATTACH TO`, `CAN RESTART` and `CAN MANAGE` on a cluster. |

### Unity Catalog objects

| Term | Meaning |
| --- | --- |
| Unity Catalog (UC) | Databricks’ central governance layer for data and AI assets: access control, lineage, auditing and discovery across workspaces. |
| Metastore | Top-level UC container, one per region, attached to workspaces. |
| Three-level namespace | `catalog.schema.object`, e.g. `prod.sales.orders`. |
| Catalog | First level of the namespace; often used to isolate environments (dev/test/prod) or business units. |
| Schema (database) | Second level; groups tables, views, volumes, functions and models. |
| Managed table | UC manages both metadata and data files in managed storage; `DROP TABLE` deletes the data. Recommended default. |
| External table | Metadata in UC, data at a path you specify in an external location; `DROP TABLE` leaves the files. |
| View | Saved query over tables; stores no data. |
| Materialized view | Precomputed, stored query result that is refreshed incrementally or fully. |
| Streaming table | Table fed incrementally by a streaming source, usually in a declarative pipeline. |
| Volume | UC object for governing non-tabular files (CSV, images, JSON) at `/Volumes/catalog/schema/volume/`. Managed or external. |
| Storage credential | UC object wrapping an Azure managed identity (access connector) or service principal used to reach storage. |
| External location | Storage path plus a storage credential; governs access to external tables and volumes. |
| Access Connector for Azure Databricks | Azure resource that provides a managed identity for UC to access ADLS Gen2. |
| Connection | UC object holding credentials to an external database (SQL Server, Snowflake, PostgreSQL etc.). |
| Foreign catalog | Catalog that mirrors an external database through a connection so it can be queried in place (**Lakehouse Federation**). |
| DDL | Data Definition Language: `CREATE`, `ALTER`, `DROP`, `COMMENT ON`. |
| AI/BI Genie | Natural-language interface (Genie space) for asking questions of data; curated with instructions, sample queries and table descriptions. |

## Domain 2: Security and governance (15–20%)

Know who gets access (principals, privileges), how access is narrowed (row filters, column masks, ABAC) and how it is audited (lineage, audit logs).

### Securing objects

| Term | Meaning |
| --- | --- |
| Securable object | Anything in UC that permissions can be granted on: metastore, catalog, schema, table, view, volume, function, model, external location, connection etc. |
| Principal | Who receives privileges: a **user**, **group** or **service principal**. Best practice is granting to groups. |
| Service principal | Non-human identity for automation (jobs, CI/CD); can be a Microsoft Entra ID service principal or Databricks-managed. |
| Managed identity | Azure identity with no secrets to manage; used through the Access Connector to reach storage and other Azure resources. |
| `GRANT` / `REVOKE` | SQL to give or remove privileges, e.g. `GRANT SELECT ON TABLE t TO data_readers`. |
| Privilege inheritance | Privileges granted on a catalog or schema flow down to current and future objects inside it. |
| `USE CATALOG` / `USE SCHEMA` | Required to reach any object inside a catalog/schema, in addition to object privileges such as `SELECT`. |
| Key privileges | `SELECT`, `MODIFY`, `CREATE TABLE`, `CREATE SCHEMA`, `READ VOLUME`, `WRITE VOLUME`, `EXECUTE`, `MANAGE`, `ALL PRIVILEGES`. |
| Object owner | Principal with full control of an object, including granting; transferable with `ALTER ... OWNER TO`. |
| Metastore admin | Role with top-level UC administration rights. |
| Dynamic view | View using functions such as `current_user()` or `is_account_group_member()` to filter rows or mask columns per user. |
| Row filter | SQL UDF attached to a table that returns which rows a user may see (row-level security). |
| Column mask | SQL UDF attached to a column that returns a masked value (e.g. `****`) for unauthorised users. |
| Secret scope | Named collection of secrets; can be **Azure Key Vault-backed** or Databricks-backed. |
| `dbutils.secrets.get()` | Reads a secret in a notebook; values are redacted in output. |

### Governance

| Term | Meaning |
| --- | --- |
| Comments / descriptions | Table and column documentation (`COMMENT ON`, or AI-generated comments) that power search and discovery. |
| Tags | Key–value labels on catalogs, schemas, tables and columns (e.g. `pii=email`). |
| Governed tags | Account-level tags with controlled allowed values and who can apply them. |
| ABAC (attribute-based access control) | Policies that apply row filters or column masks automatically to every object carrying a given tag, instead of per table. |
| Data lineage | Automatic capture of table- and column-level flows between tables, notebooks, jobs and dashboards, viewed in **Catalog Explorer**. |
| Catalog Explorer | UI for browsing UC objects, permissions, owners, history, lineage and sample data. |
| Audit logs | Records of user and system actions; available via **system tables** (`system.access.audit`) or diagnostic settings to Azure Monitor. |
| System tables | Databricks-managed tables in the `system` catalog covering audit, billing (`system.billing.usage`), lineage, compute and job history. |
| Data retention | Controls on how long data and history are kept, e.g. `delta.logRetentionDuration`, `delta.deletedFileRetentionDuration`, and `VACUUM`. |
| Delta Sharing | Open protocol for sharing live data securely without copying. **Databricks-to-Databricks** uses UC; **open sharing** uses a bearer token/credential file for any client. |
| Share / recipient / provider | A **share** is a set of tables, views or volumes; a **recipient** is who receives it; a **provider** publishes it. |

## Domain 3a: Data modelling and ingestion (part of 30–35%)

Most questions describe a source and ask for the right tool, load method or table layout.

### Modelling and layout

| Term | Meaning |
| --- | --- |
| Full vs incremental extraction | Full reloads everything each run; incremental takes only new or changed records (by watermark, timestamp or CDC). |
| Watermark (high-water mark) | Last processed value (e.g. max `modified_at`) used to pick up only newer rows. |
| File formats | **Parquet** (columnar, compressed), **Delta** (Parquet plus transaction log), **Iceberg** (open table format, readable via UniForm/managed Iceberg), **CSV** and **JSON** (row-based text, need schema handling). |
| UniForm | Delta setting that also writes Iceberg metadata so Iceberg clients can read the table. |
| Star schema | Central **fact** table (measures, events) joined to **dimension** tables (descriptive attributes). |
| Fact / dimension | Fact = measurable events at a stated grain; dimension = context such as customer, product, date. |
| Grain (granularity) | What one row represents, e.g. one order line per day. Choose the finest grain the requirements need. |
| Surrogate key | System-generated key (e.g. identity column) for a dimension row, independent of the source’s business key. |
| SCD Type 1 | Overwrite the old value; no history kept. |
| SCD Type 2 | Insert a new row per change with validity columns (`start_date`, `end_date`, `is_current`); full history kept. |
| SCD Type 3 | Keep a limited history in extra columns (e.g. `previous_value`). |
| Temporal (history) table | Table that records every version of a row over time, typically built as SCD Type 2 or from a CDC feed. |
| Partitioning | Splitting a table into folders by a low-cardinality column (e.g. `date`) so queries skip data. Avoid for small tables or high-cardinality columns. |
| Liquid clustering | Flexible, incremental data layout using `CLUSTER BY`; clustering keys can change without rewrites. Recommended over partitioning and Z-order for new tables. |
| Z-ordering | Older technique that co-locates related values within files via `OPTIMIZE ... ZORDER BY`; not compatible with liquid clustering. |
| Deletion vectors | Mark rows as deleted without rewriting whole Parquet files, speeding up `DELETE`, `UPDATE` and `MERGE`. |
| Data skipping | Delta uses per-file min/max statistics to skip files that cannot match a filter. |
| Predictive optimization | UC feature that runs `OPTIMIZE`, `VACUUM` and statistics collection automatically on managed tables. |

### Ingestion

| Term | Meaning |
| --- | --- |
| Lakeflow Connect | Managed, low-code connectors that ingest from SaaS apps (e.g. Salesforce) and databases (e.g. SQL Server) into UC, in batch or streaming. |
| Azure Data Factory (ADF) | Azure orchestration and copy service; can land data in ADLS and trigger Databricks notebooks or jobs. |
| Batch vs streaming | Batch processes a bounded set on a schedule; streaming processes data continuously or incrementally as it arrives. |
| CTAS | `CREATE TABLE ... AS SELECT`: creates and fills a table from a query in one step. |
| `CREATE OR REPLACE TABLE` | Atomically replaces a table’s definition and data while keeping its history. |
| `COPY INTO` | Idempotent SQL bulk load from files; skips files already loaded. Good for thousands of files. |
| `read_files()` | SQL table-valued function that reads files with schema inference. |
| Auto Loader | Incremental file ingestion with `cloudFiles` format; tracks processed files via checkpoints, infers and evolves schema; scales to millions of files. |
| Schema location / rescued data column | Auto Loader stores inferred schema at `cloudFiles.schemaLocation`; unexpected fields go to `_rescued_data` instead of being lost. |
| File notification vs directory listing | Auto Loader modes: notification uses Event Grid/queues for very large directories; listing scans the directory. |
| Spark Structured Streaming | Spark API treating a stream as an unbounded table (`readStream` / `writeStream`). |
| Checkpoint | Location storing a stream’s progress and state; enables exactly-once recovery after restart. |
| Trigger | When a stream processes: default micro-batch, `processingTime`, `availableNow` (process all available then stop) or continuous. |
| Output mode | `append`, `update` or `complete` for streaming writes. |
| Watermark (streaming) | `withWatermark()` threshold for late data; bounds state in windowed aggregations and stream joins. |
| Azure Event Hubs | Azure streaming ingestion service; read via its **Kafka-compatible endpoint** or the Event Hubs connector. |
| CDC (change data capture) | Capturing inserts, updates and deletes from a source system. |
| Change Data Feed (CDF) | Delta feature (`delta.enableChangeDataFeed = true`) that records row-level changes, read with `table_changes()` or `readChangeFeed`. |
| `AUTO CDC` (formerly `APPLY CHANGES INTO`) | Declarative pipeline API that applies a CDC feed to a target as SCD Type 1 or 2, handling ordering with `SEQUENCE BY`. |

## Domain 3b: Transformation, loading and data quality (part of 30–35%)

Expect SQL and PySpark snippets: know what each operator returns and how expectations behave on bad rows.

### Cleansing and transformation

| Term | Meaning |
| --- | --- |
| Data profiling | Generating summary statistics (counts, nulls, distinct values, min/max, distributions) with `describe()`, `summary()`, `dbutils.data.summarize()` or the notebook Data Profile tab. |
| Data types | Choose precise types: `DECIMAL(p,s)` for money, `DATE`/`TIMESTAMP` for time, `STRING`, `BIGINT`, `BOOLEAN`, plus complex `ARRAY`, `MAP`, `STRUCT` and semi-structured `VARIANT`. |
| Deduplication | Removing repeated rows with `dropDuplicates()`, `DISTINCT` or `ROW_NUMBER()` over a window keeping the latest. |
| Null handling | `fillna()`/`COALESCE` to replace, `dropna()` to remove, `IS NULL` checks to flag. |
| Filter / group / aggregate | `WHERE`/`filter`, `GROUP BY`/`groupBy`, and functions such as `SUM`, `COUNT`, `AVG`; `HAVING` filters after aggregation. |
| Window function | Calculation across related rows without collapsing them: `ROW_NUMBER`, `RANK`, `LAG`, `LEAD`, running totals with `OVER (PARTITION BY ... ORDER BY ...)`. |
| Join types | `INNER`, `LEFT`/`RIGHT`/`FULL OUTER`, `LEFT SEMI` (rows with a match, left columns only), `LEFT ANTI` (rows without a match), `CROSS`. |
| Broadcast join | Small table copied to every executor to avoid shuffling the large table. |
| `UNION` / `UNION ALL` | Stack rows; `UNION` removes duplicates, `UNION ALL` keeps them. In PySpark, `unionByName` matches columns by name. |
| `INTERSECT` / `EXCEPT` | Rows present in both inputs / rows in the first input but not the second. |
| Denormalisation | Joining related tables into one wide table to speed up reads (common in Gold). |
| `PIVOT` / `UNPIVOT` | Turn row values into columns / turn columns into rows. |
| `explode()` | Turns each array element into its own row. |

### Loading

| Term | Meaning |
| --- | --- |
| `MERGE INTO` (upsert) | Matches source to target on a key and runs `WHEN MATCHED UPDATE/DELETE` and `WHEN NOT MATCHED INSERT`; the standard way to apply changes and SCD logic. |
| `INSERT INTO` | Appends rows. |
| `INSERT OVERWRITE` | Replaces table or partition contents. |
| Write modes | PySpark `append`, `overwrite`, `error`/`errorifexists`, `ignore`. |
| `replaceWhere` | Overwrites only rows matching a predicate. |
| Idempotent load | A load that gives the same result if rerun (e.g. MERGE, COPY INTO), so retries do not duplicate data. |

### Data quality

| Term | Meaning |
| --- | --- |
| Schema enforcement | Delta rejects writes whose columns or types do not match the table. |
| Schema evolution | Allowing new columns on write with `mergeSchema` (or `autoMerge` for MERGE). |
| Schema drift | Source schema changing over time; managed with Auto Loader’s evolution modes (`addNewColumns`, `rescue`, `failOnNewColumns`, `none`). |
| `NOT NULL` constraint | Blocks writes with nulls in that column. |
| `CHECK` constraint | Boolean rule each row must satisfy (e.g. `amount > 0`); failing writes are rejected. |
| Primary / foreign key constraints | Informational in UC (not enforced); document relationships and help the optimiser. |
| Validation checks | Rules for nullability, cardinality (expected distinct count or uniqueness), range and data type. |
| Expectation | Data quality rule in a declarative pipeline, e.g. `CONSTRAINT valid_id EXPECT (id IS NOT NULL)`. |
| Expectation actions | **Warn** (default: keep row, record metric), **`ON VIOLATION DROP ROW`** (discard bad rows), **`ON VIOLATION FAIL UPDATE`** (stop the update). |
| Quarantine pattern | Routing invalid rows to a separate table for review instead of dropping them. |
| Pipeline event log | Table holding pipeline run events and expectation pass/fail metrics. |

## Domain 4a: Pipelines, Lakeflow Jobs and DevOps (part of 30–35%)

Know when to use declarative pipelines versus notebooks, how jobs are wired and triggered, and how Asset Bundles move code between environments.

### Pipelines

| Term | Meaning |
| --- | --- |
| Lakeflow Spark Declarative Pipelines (formerly DLT) | Framework where you declare tables and their queries; Databricks handles dependencies, orchestration, retries, incremental processing and data quality. |
| Pipeline dataset types | **Streaming table** (incremental, append-style sources), **materialized view** (recomputed or incrementally refreshed results), **temporary view** (intermediate, not published). |
| Triggered vs continuous mode | Triggered processes available data then stops; continuous keeps running for low latency. |
| Development vs production mode | Development reuses the cluster and skips retries for fast iteration; production restarts clusters and retries on failure. |
| Full refresh | Reprocesses all data from scratch, clearing state and checkpoints. |
| Notebook pipeline | Imperative pipeline built from notebooks; more control over logic but you code dependencies, retries and quality yourself. |
| Order of operations | Typical flow: ingest (Bronze) → cleanse and conform (Silver) → aggregate and model (Gold) → serve. |
| Error handling | `try/except` in notebooks, task retries, expectations, `dbutils.notebook.exit()` to return status, and alerts. |
| `dbutils.notebook.run()` | Calls another notebook with parameters and a timeout, returning its exit value. |
| `%run` | Includes another notebook’s code inline in the current session. |
| Widgets / parameters | Notebook input values (`dbutils.widgets`) passed by jobs at run time. |

### Lakeflow Jobs

| Term | Meaning |
| --- | --- |
| Lakeflow Jobs (formerly Workflows) | Databricks’ orchestrator for running tasks on schedules or triggers. |
| Task | Unit of work in a job: notebook, Python script, wheel, JAR, SQL, pipeline, dbt, another job, etc. |
| Task dependencies (precedence) | `depends_on` builds a DAG of tasks; **Run if** conditions (`All succeeded`, `At least one failed`, `All done` etc.) control when a task runs. |
| If/else condition task | Branches the job based on a value or expression. |
| For each task | Runs a nested task once per item in a list. |
| Task values | `dbutils.jobs.taskValues.set/get` to pass small values between tasks. |
| Job parameters | Key–value inputs shared across a job’s tasks; dynamic references such as `{{job.run_id}}`. |
| Triggers | **Scheduled** (cron), **file arrival**, **table update**, **continuous**, or manual/API. |
| Job cluster vs shared job cluster | Each task can have its own job compute or reuse a cluster across tasks in the run. |
| Retries | Per-task retry count and interval for automatic restarts after failure. |
| Timeout | Maximum run time before a task or job is stopped. |
| Max concurrent runs | Limit on overlapping runs of the same job. |
| Notifications / alerts | Email, webhook, Slack or Teams on start, success, failure or duration thresholds. |
| Repair run | Reruns only the failed and skipped tasks of a job run, not the successful ones. |

### Development lifecycle

| Term | Meaning |
| --- | --- |
| Git folders (formerly Repos) | Workspace folders linked to a Git repository (Azure DevOps, GitHub) for clone, commit, push, pull and branch. |
| Branching strategy | e.g. feature branches merged into `main` through pull requests; release branches for production. |
| Pull request (PR) | Request to merge a branch after review and checks. |
| Merge conflict | Competing changes to the same lines; resolved in the Git UI or IDE before merging. |
| Unit test | Tests a single function in isolation (e.g. `pytest` on transformation logic with small DataFrames). |
| Integration test | Tests components working together, such as a pipeline reading real tables. |
| End-to-end test | Runs the full pipeline from source to Gold in a test environment. |
| UAT | User acceptance testing: business users confirm results meet requirements. |
| Databricks Asset Bundles (DABs) | Infrastructure-as-code for Databricks: YAML (`databricks.yml`) defining jobs, pipelines and other resources plus code, deployed per **target** (dev, staging, prod). |
| Bundle target | Environment section in `databricks.yml` with its own workspace, mode and variables. |
| Bundle CLI commands | `databricks bundle init`, `validate`, `deploy -t <target>`, `run`, `destroy`. |
| Databricks CLI | Command-line tool for the REST API, bundles, workspace files and secrets. |
| REST API | HTTP API (e.g. Jobs API 2.2) used for automation and CI/CD. |
| CI/CD | Automated build, test and deploy (e.g. Azure DevOps Pipelines or GitHub Actions running `bundle deploy`). |

## Domain 4b: Monitoring, troubleshooting and optimisation (part of 30–35%)

Scenario questions give a symptom (slow stage, out-of-memory, rising cost) and ask for the cause or fix.

### Spark performance

| Term | Meaning |
| --- | --- |
| Spark UI | Web UI showing jobs, stages, tasks, storage, executors and SQL plans for a cluster. |
| Job / stage / task | An action creates a **job**; it splits into **stages** at shuffle boundaries; each stage runs one **task** per partition. |
| DAG (Directed Acyclic Graph) | Execution plan of stages and their dependencies, shown in the Spark UI. |
| Query profile | Per-operator view of a SQL or serverless query showing time, rows and bytes, used to find bottlenecks. |
| Shuffle | Redistributing data across executors for wide operations; expensive in network and disk I/O. |
| `spark.sql.shuffle.partitions` | Number of partitions after a shuffle (default 200); AQE can tune it automatically. |
| Data skew | Some partitions much larger than others, so a few tasks run far longer. Fixes: AQE skew join, salting, broadcast join, better keys. |
| Spill | Data written to disk because it does not fit in executor memory; seen as spill (memory/disk) in the UI. Fixes: larger nodes, more partitions, less skew. |
| Adaptive Query Execution (AQE) | Re-optimises plans at run time: coalesces partitions, switches join strategies, handles skew. On by default. |
| Caching | `cache()`/`persist()` keeps a DataFrame in memory; the **disk cache** (formerly Delta cache) keeps remote files on local SSD. Unpersist when done. |
| `repartition` vs `coalesce` | `repartition(n)` reshuffles to any partition count; `coalesce(n)` only reduces partitions without a full shuffle. |
| Small file problem | Many tiny files slow reads; fixed by `OPTIMIZE`, auto compaction and optimised writes. |
| Out of memory (OOM) | Driver or executor exceeds memory, e.g. from `collect()` on large data or heavy skew. |
| Cluster restart | Clears state and memory; used after library changes or to recover from driver issues. |

### Delta table maintenance

| Term | Meaning |
| --- | --- |
| `OPTIMIZE` | Compacts small files into larger ones (bin-packing) and applies clustering or Z-order. |
| `VACUUM` | Deletes data files no longer referenced by the table and older than the retention period (default 7 days). Limits time travel. |
| Auto compaction / optimized writes | Table properties that compact files after writes and reduce small files during writes. |
| `ANALYZE TABLE ... COMPUTE STATISTICS` | Collects statistics that help the optimiser choose plans. |

### Monitoring, jobs and cost

| Term | Meaning |
| --- | --- |
| Run / repair / restart / cancel | Job run controls: repair reruns failed tasks; cancel stops an active run. |
| Job run history | Per-run view of task status, duration, logs and output, plus a timeline (Gantt) of tasks. |
| Driver logs / event log | Cluster stdout, stderr and log4j output, and the cluster’s lifecycle events (resize, termination). |
| Cost monitoring | `system.billing.usage` with list prices, cluster tags, budgets and compute policies to track and control spend. |
| Azure Monitor | Azure’s monitoring platform for metrics, logs and alerts. |
| Log Analytics workspace | Azure Monitor store queried with KQL; receives Databricks diagnostic logs via **diagnostic settings**. |
| Diagnostic settings | Azure configuration that streams Databricks logs (jobs, clusters, accounts, Unity Catalog) to Log Analytics, Storage or Event Hubs. Requires Premium tier. |
| Azure Monitor alert | Rule on a metric or log query that fires notifications or actions. |
| Databricks SQL alert | Alert on a SQL query result crossing a threshold. |

## Commonly confused pairs

These contrasts are where exam distractors usually sit.

| Pair | Choose the first when… | Choose the second when… |
| --- | --- | --- |
| Job compute vs all-purpose compute | Scheduled production runs; lowest cost | Interactive development and exploration |
| Serverless vs classic compute | Fast start-up, no infrastructure to manage | You need custom VNet, specific VM types or init scripts |
| Managed vs external table | Default; UC manages files and lifecycle | Data must stay at a set path or be shared with other engines |
| Auto Loader vs `COPY INTO` | Continuous or very large file volumes, schema evolution | Simple, idempotent SQL batch loads of a modest number of files |
| Lakeflow Connect vs ADF | Managed connectors straight into UC | Broader Azure orchestration or sources Lakeflow Connect lacks |
| Declarative pipeline vs notebook pipeline | You want managed dependencies, retries, quality and incremental processing | You need full custom control of logic |
| Streaming table vs materialized view | Append-only or incremental sources | Aggregations or joins whose results change |
| Liquid clustering vs partitioning | Most new tables; keys may change | Very large tables with a clear, low-cardinality filter column |
| Liquid clustering vs Z-order | New tables (recommended) | Existing tables already using Z-order |
| SCD Type 1 vs Type 2 | History is not needed | Full history of changes is needed |
| `OPTIMIZE` vs `VACUUM` | Too many small files, slow reads | Storage cost from old unreferenced files |
| `UNION` vs `UNION ALL` | Duplicates must be removed | Keep all rows (faster) |
| `repartition` vs `coalesce` | Increase partitions or rebalance | Only reduce partitions cheaply |
| Expectation warn vs drop vs fail | Track issues only | Drop bad rows / stop the update on any bad row |
| Row filter vs column mask | Hide whole rows | Hide or redact column values |
| ABAC vs direct grants | Policy should follow tags across many tables | Simple, per-object access |
| Service principal vs managed identity | Identity for jobs, CI/CD and API calls | Azure resource access with no secrets (e.g. storage via Access Connector) |
| Repair run vs re-run | Rerun only failed tasks | Rerun the whole job |
| CDF vs CDC | Reading changes from a Delta table | Capturing changes from a source system |

## Sources

- [Study guide for Exam DP-750 (Microsoft Learn)](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/dp-750)
- [Course DP-750T00-A: Implement data engineering solutions using Azure Databricks](https://learn.microsoft.com/training/courses/dp-750t00)

Definitions are summarised from Azure Databricks documentation. Product features change often, so confirm anything critical against current Microsoft Learn pages before the exam.

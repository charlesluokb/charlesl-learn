# DP-750 Five-Day Study Plan
**Exam:** Implementing Data Engineering Solutions Using Azure Databricks (Azure Databricks Data Engineer Associate)
**Prepared for:** Charles Luo, Technical Architect, Defra – MMO
**Profile:** 20+ years in software development, database system design, Java, Python and Ruby

---

## How this plan is tuned to you

You already know most of the general material: SQL, relational modelling, SCDs, partitioning, Git, branching, PRs, testing strategy and Python. The exam rewards **Databricks-specific behaviour**: which compute type, which ingestion tool, which Unity Catalog feature or which Lakeflow option fits a given scenario. This plan therefore:

- **Skims** what you know and focuses on where Databricks differs (Delta semantics, the Unity Catalog permission model, declarative pipelines, Spark execution).
- **Spends most time on the two heaviest domains**: *Prepare and process data* (30–35%) and *Deploy and maintain pipelines and workloads* (30–35%). Together they make up about two-thirds of the exam.
- **Makes every day hands-on.** Scenario questions are much easier once you've clicked through the UI and seen the errors.

**Daily rhythm (about 7–8 hours):** 1 hr reading the docs or Learn path, then 4–5 hrs in a lab, then 1 hr writing notes and gotchas, then 30–60 min of practice questions.

**Before Day 1 (30 min):** Get an Azure Databricks workspace on the **Premium** tier with **Unity Catalog** enabled (a Kainos sandbox subscription or your own trial). Install the **Databricks CLI** and connect a Git repo to the workspace. Book the exam for the day after Day 5, or Day 5 afternoon if you're confident. Take the **official Practice Assessment** (AI Skills Navigator) cold to get a baseline.

---

## Day 1: Environment, compute and Unity Catalog objects
**Domain:** Set up and configure an Azure Databricks environment (15–20%)
**Learn path:** *Set up and configure an Azure Databricks environment* (~6 hr 49 min; skim the parts you know)

### Focus
| Topic | What to master | Your shortcut |
|---|---|---|
| Compute types | Job compute vs serverless vs SQL warehouse vs classic all-purpose vs shared; when each is cheapest or required | Think of it like choosing between app server tiers. Learn the *decision rules*. |
| Compute settings | Autoscaling, auto-termination, node types, pools, Photon, runtime/Spark versions, ML runtime | Learn which settings reduce cost and which reduce start-up time (pools). |
| Access modes and permissions | Standard (shared) vs dedicated (single-user) access mode; CAN ATTACH TO / CAN RESTART / CAN MANAGE | UC data access depends on access mode, which is a common exam trap. |
| Libraries | Cluster vs notebook-scoped (`%pip`) vs UC volumes for wheels/JARs | |
| UC hierarchy | Metastore → catalog → schema → table/view/volume/function; naming for dev/test/prod isolation and external sharing | Maps onto database → schema design you already do. Learn the *three-level namespace* and workspace–catalog binding. |
| Tables | Managed vs external tables, views, **materialized views**, DDL on each | Key point: `DROP` on managed deletes data, on external it doesn't. |
| Foreign catalogs | Lakehouse Federation: connection → foreign catalog | |
| AI/BI Genie | Writing Genie space instructions for data discovery | Light coverage. Read one doc page and try it once. |

### Lab
1. Create an all-purpose cluster, a job cluster definition, a pool and a serverless SQL warehouse. Compare start-up times and settings.
2. Create `mmo_dev` and `mmo_prod` catalogs, with `bronze`/`silver`/`gold` schemas and a volume.
3. Create a managed table, an external table (on ADLS via an external location and storage credential), a view and a materialized view. Drop each and observe what happens to the data.
4. Set up a foreign catalog against an Azure SQL DB (a good stand-in for MMO's SRDB).

---

## Day 2: Security and governance in Unity Catalog
**Domain:** Secure and govern Unity Catalog objects (15–20%)
**Learn path:** *Secure and govern Unity Catalog objects in Azure Databricks* (~3 hr 35 min)

### Focus
| Topic | What to master |
|---|---|
| Privileges | `GRANT`/`REVOKE` to users, groups and service principals; **privilege inheritance**; `USE CATALOG` + `USE SCHEMA` + `SELECT` needed together; ownership |
| Fine-grained access | Row filters and column masks (SQL UDF-based); dynamic views; table- and column-level control |
| ABAC | Governed **tags** + **policies** to apply filters and masks at scale |
| Secrets and identity | Key Vault-backed secret scopes, `dbutils.secrets.get`; **service principals** for jobs; **managed identities** via the Access Connector for storage credentials |
| Discovery and lineage | Table/column comments, Catalog Explorer (owner, history, dependencies, lineage) |
| Retention and audit | Retention policies, `VACUUM` retention vs time travel; audit logs and system tables (`system.access.audit`) |
| Delta Sharing | Databricks-to-Databricks vs open sharing; shares, recipients, providers; securing shares (partitions, views, token expiry) |

### Your shortcut
This is your strongest area if you've done RBAC or DB security design. Spend your time on the **UC-specific mechanics**: the inheritance model, `USE` privileges, how row filters and masks are attached, and the difference between storage credentials and external locations.

### Lab
1. Create two groups (analysts, engineers) and a service principal. Grant the smallest set of privileges and test what each can see.
2. Add a row filter (e.g., analysts only see one region) and a column mask (e.g., mask vessel owner names).
3. Tag columns as `pii` and apply an ABAC policy.
4. Store a secret in Key Vault, create the secret scope and read it from a notebook.
5. Create a Delta Share of a gold table to a recipient.
6. Query `system.access.audit` and view lineage for a table in Catalog Explorer.

---

## Day 3: Data modelling and ingestion (heavy-weight domain, part 1)
**Domain:** Prepare and process data (30–35%)
**Learn path:** *Prepare and process data with Azure Databricks* (~7 hr 3 min), first half

### Focus
| Topic | What to master | Your shortcut |
|---|---|---|
| Ingestion tool choice | **Lakeflow Connect** (managed connectors) vs notebooks vs **Azure Data Factory** | Learn the "which tool for this scenario" rules. |
| Load method and formats | Batch vs streaming; Delta vs Parquet vs CSV/JSON vs **Iceberg** | |
| Modelling | SCD type choice (1 vs 2), granularity, temporal/history tables, managed vs unmanaged | Already familiar. Just learn the Delta implementations (CDF, `MERGE`-based SCD2, `APPLY CHANGES`/AUTO CDC). |
| Layout optimisation | Partitioning vs **liquid clustering** vs **Z-ORDER**, **deletion vectors** | Key point: liquid clustering replaces partitioning and Z-ORDER for most new tables. Know when partitioning still makes sense (very large tables, low-cardinality columns). |
| SQL ingestion | `CTAS`, `CREATE OR REPLACE TABLE`, `COPY INTO` (idempotent, file tracking) | |
| Streaming | Spark Structured Streaming: triggers (`availableNow`, processingTime), checkpoints, output modes, watermarks; **Event Hubs** (Kafka endpoint) | The streaming model is the biggest new concept if you haven't used Spark. Spend time on it. |
| Auto Loader | `cloudFiles`, schema inference and evolution, rescued data column, directory listing vs file notification | |
| CDC | **Change Data Feed** (`readChangeFeed`), ingesting CDC feeds into SCD1/SCD2 | |

### Lab
1. Land sample CSV/JSON files (e.g., public fisheries or landings data) in a volume.
2. Ingest them three ways: `COPY INTO`, Auto Loader in a notebook, and `CTAS`. Re-run each and note which are idempotent.
3. Stream from Event Hubs (or a rate source) into a bronze Delta table with a checkpoint. Stop and restart it.
4. Enable Change Data Feed on silver. Implement SCD2 with `MERGE`, then again with `AUTO CDC`/`APPLY CHANGES` in a pipeline.
5. Create one table with liquid clustering and one partitioned + Z-ORDERed. Compare with `DESCRIBE DETAIL`.

---

## Day 4: Transform, data quality, pipelines and Lakeflow Jobs (heavy-weight domains)
**Domains:** Prepare and process data (rest) + Deploy and maintain pipelines and workloads (30–35%)
**Learn paths:** Rest of *Prepare and process data*; *Deploy and maintain data pipelines and workloads* (~6 hr 11 min), first half

### Morning: transformation and quality
| Topic | What to master |
|---|---|
| Profiling | `display()` data profile, `DESCRIBE`/`summary()`, distribution checks |
| Cleansing | Duplicates (`dropDuplicates`, window + `row_number`), nulls/missing, type choices |
| Transforms | Joins, `UNION`/`INTERSECT`/`EXCEPT`, denormalise, `PIVOT`/`UNPIVOT`, aggregations. *These are routine for you, so just learn the PySpark API and Databricks SQL syntax.* |
| Loading | `MERGE` vs `INSERT` vs append; `INSERT OVERWRITE`; idempotency |
| Quality | `NOT NULL` and `CHECK` constraints, **schema enforcement vs schema evolution** (`mergeSchema`, Auto Loader schema evolution modes), **pipeline expectations** (`EXPECT … ON VIOLATION DROP ROW / FAIL UPDATE`, warn) |

### Afternoon: pipelines and jobs
| Topic | What to master |
|---|---|
| Notebook vs **Lakeflow Spark Declarative Pipelines** (formerly DLT) | When to use each; streaming tables vs materialized views; triggered vs continuous; development vs production mode |
| Lakeflow Jobs | Multi-task DAGs, task dependencies and **run-if conditions** (precedence), `If/else` and `For each` tasks, task values and parameters |
| Triggers and scheduling | Cron schedules, file-arrival triggers, table-update triggers, continuous jobs |
| Reliability | Retries, timeouts, alerts and notifications, automatic restart for jobs and pipelines, error handling in notebooks (`try/except`, `dbutils.notebook.exit`) |

### Lab
1. Build a declarative pipeline: Auto Loader into bronze, then a silver step with expectations (one `DROP ROW`, one `FAIL UPDATE`), then a gold materialized view.
2. Wrap it in a Lakeflow Job with a downstream notebook task, a run-if-failed cleanup task, a retry policy, an email alert and a file-arrival trigger.
3. Deliberately break the schema of an incoming file. Watch enforcement fail, then fix it with schema evolution.

---

## Day 5: DevOps, monitoring and optimisation, then exam rehearsal
**Domain:** Deploy and maintain pipelines and workloads (rest)
**Learn path:** Rest of *Deploy and maintain data pipelines and workloads*

### Morning: SDLC and Asset Bundles (about 2.5 hrs)
| Topic | Your shortcut |
|---|---|
| Git folders, branching, PRs, conflict resolution | You know this. Just learn the **Databricks Git folder** workflow and its limits (30 min). |
| Testing strategy (unit, integration, E2E, UAT) | You know this. Learn how to unit-test PySpark (pytest + local/Databricks Connect) and where integration tests run (30 min). |
| **Databricks Asset Bundles** | New material: `databricks.yml`, targets (dev/staging/prod), variables, resources (jobs, pipelines), `databricks bundle validate / deploy / run`; deploying via **REST API**; CI/CD from GitHub Actions or Azure DevOps. *This is high-yield.* |

**Lab:** Turn Day 4's pipeline and job into a bundle with dev and prod targets. Deploy it with the CLI, then trigger a run through the REST API.

### Midday: monitoring and optimisation (about 2 hrs)
| Topic | What to master |
|---|---|
| Cost and consumption | System tables (`system.billing.usage`), cluster policies, right-sizing |
| Job troubleshooting | **Repair run** vs restart vs stop; reading task failures |
| Spark performance | Spark UI, DAG, stages and tasks, query profile; diagnosing **skew, spill, shuffle and caching** issues; AQE, broadcast joins |
| Delta maintenance | `OPTIMIZE`, `VACUUM` (retention and time travel trade-off), predictive optimisation |
| Azure Monitor | Diagnostic settings → **Log Analytics** log streaming; Azure Monitor alerts |

**Lab:** Run a skewed join, find it in the Spark UI and fix it (broadcast or salting, AQE). Run `OPTIMIZE` + `VACUUM`. Enable diagnostic settings to a Log Analytics workspace and create one alert.

### Afternoon: exam rehearsal (about 2.5 hrs)
1. Take the **official Practice Assessment** again and compare it with your Day 0 baseline.
2. For every wrong answer, map it to the skills outline and re-read that docs page.
3. Try the **exam sandbox** to get used to the question formats (the exam is 120 minutes, proctored, and may include interactive components).
4. Write a one-page cheat sheet of decision rules (see below) and review it the morning of the exam.

---

## Decision-rule cheat sheet (build this out as you go)
- **Scheduled production job:** job compute or serverless jobs, not all-purpose.
- **BI/SQL users:** SQL warehouse (serverless where available).
- **Incremental files from cloud storage:** Auto Loader (scales, schema evolution); **COPY INTO** for simpler, smaller, idempotent SQL loads.
- **SaaS or database sources with managed connectors:** Lakeflow Connect. **Complex orchestration across many Azure services:** Azure Data Factory.
- **New table layout:** liquid clustering by default. Use partitioning only for very large tables with a low-cardinality filter column.
- **Declarative quality rules + managed streaming:** Lakeflow Spark Declarative Pipelines with expectations. **Full imperative control:** notebook.
- **Fix a failed multi-task run without re-running successful tasks:** repair run.
- **Share data with another org:** Delta Sharing (open sharing for non-Databricks recipients).
- **Mask or filter for many tables at once:** ABAC tags + policies. **Single table:** row filter or column mask.

---

## Key resources
- Exam DP-750 study guide (official skills outline): https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/dp-750
- Certification page (Learn course, practice assessment, exam sandbox, booking): https://learn.microsoft.com/en-us/credentials/certifications/implementing-data-engineering-solutions-using-azure-databricks/
- Azure Databricks documentation: https://learn.microsoft.com/en-us/azure/databricks/

## Exam facts
- Passing score: 700
- Duration: 120 minutes, proctored
- Price: $165 USD (varies by country)
- Renewal: annual, through a free online assessment on Microsoft Learn
- Tip: register with a personal Microsoft account so your exam records stay with you if you change employer.

## MMO relevance
Use MMO-flavoured sample data in the labs (landings, vessels, licences) where you can. The lab work then also serves as early prototyping for the Databricks Lakehouse option (Option 4) and as preparation for any reuse of Defra's Databricks-based DASH platform (Option 2) during Alpha.

# DP-750 Five-Day Study Plan (revised 11 December 2026)
**Exam:** Implementing Data Engineering Solutions Using Azure Databricks (Azure Databricks Data Engineer Associate)
**Prepared for:** Charles Luo, Technical Architect, Defra – MMO
**Study window:** Monday 14 – Friday 18 December 2026 (approved study leave)
**Profile:** 20+ years in software development, database system design, Java, Python and Ruby

---

## What changed in this revision
Checked line by line against the official Microsoft Learn DP-750 study guide (skills measured as of 11 March 2026):

1. **Added outline items the first version missed or only touched on:** designing the order of operations in a pipeline; notebook pipelines with precedence constraints; extraction type (full vs incremental) and source configuration; cardinality, range and data-type validation checks; audit logging through diagnostic settings; cluster restart as a troubleshooting step.
2. **Moved Spark's execution model to Day 1.** For an experienced Java/Python and database engineer, the real gap isn't syntax. It's how Spark runs work across a cluster: lazy evaluation, partitions, shuffles and stages. Learning it early makes Days 3–5 easier, especially the skew, spill and shuffle troubleshooting on Day 5.
3. **Added Azure Data Factory, Entra ID and Azure Monitor basics.** The guide expects candidates to be *familiar* with all three.
4. **Shortened the parts that overlap with your experience.** Less time on SQL, modelling theory, SCDs, Git and testing. More time on Lakeflow, Unity Catalog mechanics, Asset Bundles and Spark troubleshooting.
5. **Added a backup lab option** in case the Azure sandbox subscription isn't ready by Monday.
6. **Mapped days to real dates and added a checkpoint** at the end of each day.

---

## How this plan is tuned to you

| Your experience | What it already covers | What's still new for you |
|---|---|---|
| Database system design | DDL, constraints, SCD types, granularity, temporal/history tables, partitioning concepts, joins and set operators | Delta Lake behaviour (time travel, `MERGE`, Change Data Feed, deletion vectors), liquid clustering, managed vs external tables in Unity Catalog |
| Java / Python | PySpark syntax, unit testing, error handling | Spark's distributed execution (DAGs, stages, shuffles, skew, spill), Structured Streaming semantics |
| SDLC / Git | Branching, PRs, conflict resolution, testing strategy | Databricks Git folders, **Databricks Asset Bundles**, deploying with the CLI and REST API |
| Architecture | Choosing between options, security design | Databricks-specific decision rules (which compute, which ingestion tool, which governance feature) |

**Ruby** doesn't come up on the exam. The exam uses SQL and Python only (no Scala).

**Exam weightings:** set up and configure the environment (15–20%), secure and govern Unity Catalog (15–20%), **prepare and process data (30–35%)**, **deploy and maintain pipelines and workloads (30–35%)**. Days 3–5 cover the two heavy domains.

**Daily rhythm (about 7–8 hours):** 1 hr reading the docs or Learn path, 4–5 hrs hands-on lab, 1 hr writing notes and gotchas into your cheat sheet, 30–60 min of practice questions.

---

## Before Day 1 (Friday 11 – Sunday 13 December, about 1 hour)
- **Lab environment.** Ideally the Kainos Azure sandbox with a **Premium** Databricks workspace and Unity Catalog. **If it isn't ready by Monday**, use a personal Azure free trial for Days 1–2 and chase the sandbox. Days 1, 2 and 5 need the Azure pieces (Key Vault, managed identity, storage credentials, Event Hubs, Log Analytics), so they're the hardest to do without it.
- Install the **Databricks CLI**, connect a Git repo, download some public data (e.g., MMO/UK sea fisheries landings statistics).
- Take the **official Practice Assessment** (AI Skills Navigator) cold. Note your weakest domain and give it extra time during the week.
- Check the **change log** on the live study guide page in case the outline has been updated since March 2026.
- Provisionally book the exam for **Monday 21 or Tuesday 22 December**. That leaves the weekend to revise and avoids sitting it straight after the heavy final day.

---

## Day 1 (Mon 14 Dec): Spark fundamentals, compute and Unity Catalog objects
**Domain:** Set up and configure an Azure Databricks environment (15–20%)
**Learn path:** *Set up and configure an Azure Databricks environment* (~6 hr 49 min; skim the parts you know)

### Morning: Spark execution model (about 1.5 hrs, new for you)
- Driver and executors, partitions, lazy transformations vs actions, narrow vs wide transformations (shuffles), jobs → stages → tasks, Adaptive Query Execution, broadcast joins.
- **Your shortcut:** think of it as a distributed query planner. You already know how query plans work from database tuning, so map `EXPLAIN` and the Spark UI onto that.

### Compute and environment
| Topic | What to master |
|---|---|
| Compute types | Job compute vs serverless vs SQL warehouse vs classic all-purpose vs shared; **choosing the right type for each scenario** |
| Performance settings | CPU, node count, node type, cluster size, autoscaling, auto-termination, **pools** (faster start-up) |
| Feature settings | Photon, Databricks Runtime/Spark version, ML runtime |
| Libraries | Compute-scoped vs notebook-scoped (`%pip`) vs libraries stored in UC volumes |
| Compute permissions | CAN ATTACH TO / CAN RESTART / CAN MANAGE; **access modes** (standard/shared vs dedicated/single-user) and what each allows in Unity Catalog |

### Unity Catalog objects
| Topic | What to master |
|---|---|
| Hierarchy and naming | Metastore → catalog → schema → table/view/volume/function; naming conventions for **isolation, dev/test/prod and external sharing**; workspace–catalog binding |
| Objects | Create catalogs, schemas, **volumes**, tables, views, **materialized views** |
| DDL | Managed vs external tables (`DROP` on a managed table deletes the data; on an external table it doesn't); storage credentials and external locations |
| Foreign catalogs | Lakehouse Federation: connection → foreign catalog |
| AI/BI Genie | Writing Genie space instructions for data discovery (light coverage) |

### Lab
1. Create an all-purpose cluster, a pool, a job cluster definition and a serverless SQL warehouse. Compare start-up times.
2. Run a wide transformation (group by + join) and inspect the stages, the shuffle and the plan in the Spark UI and with `EXPLAIN`.
3. Create `mmo_dev` / `mmo_prod` catalogs with `bronze`/`silver`/`gold` schemas and a volume.
4. Create managed and external tables, a view and a materialized view. Drop each one and check what happens to the data.
5. Create a foreign catalog over an Azure SQL Database (a stand-in for MMO's SRDB). Write one Genie instruction.

**Checkpoint:** Can you choose a compute type and access mode for any scenario, and explain why a stage boundary exists?

---

## Day 2 (Tue 15 Dec): Security, identity and governance
**Domain:** Secure and govern Unity Catalog objects (15–20%)
**Learn path:** *Secure and govern Unity Catalog objects in Azure Databricks* (~3 hr 35 min)

You know the concepts from RBAC and database security design. Today is mostly about **how Unity Catalog and Azure implement them**.

| Topic | What to master |
|---|---|
| Privileges | `GRANT`/`REVOKE` to users, groups and **service principals**; inheritance down the hierarchy; `USE CATALOG` + `USE SCHEMA` + `SELECT` are all needed; ownership |
| Fine-grained access | Table- and column-level access; **row filters and column masks** (SQL UDFs); dynamic views |
| ABAC | Governed **tags** + **policies** to apply filters and masks to many tables at once |
| Secrets | Key Vault-backed secret scopes, `dbutils.secrets.get`, secret redaction in output |
| Authentication | **Service principals** for data access (jobs, CI/CD, OAuth M2M); **managed identities** through the Access Connector for Azure Databricks (storage credentials) |
| Discovery | Table and column comments and descriptions, and keeping them in place when tables are replaced |
| Retention | Data retention policies; `VACUUM` retention vs time travel window; `delta.deletedFileRetentionDuration` / `logRetentionDuration` |
| Lineage | Catalog Explorer: owner, history, dependencies, lineage |
| Audit | System tables (`system.access.audit`) **and** Azure diagnostic settings for workspace audit logs |
| Delta Sharing | Databricks-to-Databricks vs open sharing; shares, recipients, providers; sharing only selected partitions or views, token lifetime, IP access lists |

### Lab
1. Create `analysts` and `engineers` groups and a service principal. Grant the smallest set of privileges each needs and test as each one.
2. Add a row filter (one region only) and a column mask (vessel owner names). Then apply the same rules through tags + an ABAC policy.
3. Create a Key Vault secret scope and read a secret in a notebook. Create a storage credential with a managed identity.
4. Add comments, then run `CREATE OR REPLACE` and see what happens to them. Check lineage in Catalog Explorer.
5. Query `system.access.audit` and turn on diagnostic settings for the workspace.
6. Share a gold table to a recipient.

**Checkpoint:** Can you trace exactly which privileges a principal needs to read one column of one table?

---

## Day 3 (Wed 16 Dec): Data modelling and ingestion
**Domain:** Prepare and process data (30–35%), part 1
**Learn path:** *Prepare and process data with Azure Databricks* (~7 hr 3 min), first half

### Modelling (about 1.5 hrs, mostly review for you)
| Topic | Focus for you |
|---|---|
| Ingestion design | **Extraction type** (full vs incremental/CDC) and **source configuration** (file type, location, schema) |
| Tool choice | **Lakeflow Connect** (managed connectors) vs notebooks vs **Azure Data Factory** |
| Load method and format | Batch vs streaming; Delta vs Parquet vs CSV/JSON vs **Iceberg** |
| SCD, granularity, temporal tables | You know the theory. Learn the Delta versions: Change Data Feed, SCD2 with `MERGE`, `AUTO CDC` / `APPLY CHANGES` |
| Layout | Partitioning vs **liquid clustering** vs **Z-ORDER**; **deletion vectors**. New tables usually use liquid clustering; partition only very large tables on a low-cardinality column. |
| Managed vs unmanaged | When to choose each |

### Ingestion (about 4 hrs, mostly new for you)
| Topic | What to master |
|---|---|
| SQL methods | `CTAS`, `CREATE OR REPLACE TABLE`, `COPY INTO` (idempotent, tracks which files it has loaded) |
| Notebooks | Batch and streaming reads/writes |
| Structured Streaming | Triggers (`availableNow`, processingTime, continuous), **checkpoints**, output modes, watermarks, exactly-once delivery |
| Event Hubs | Reading through the Kafka-compatible endpoint; authentication |
| Auto Loader | `cloudFiles`, schema inference and evolution modes, rescued data column, directory listing vs file notification |
| CDC | Ingesting a CDC feed; reading Change Data Feed (`readChangeFeed`) |
| Lakeflow Connect | Batch and streaming ingestion from managed connectors |
| ADF familiarity | Databricks notebook/job activity in an ADF pipeline; linked service authentication (managed identity) |

### Lab
1. Load sample files into a volume. Ingest them with `COPY INTO`, Auto Loader and `CTAS`, then re-run each to see which are idempotent.
2. Stream from Event Hubs (or a rate source) into bronze with a checkpoint. Stop it, restart it, and check that nothing was duplicated.
3. Turn on Change Data Feed on silver. Build SCD2 with `MERGE`, then again with `AUTO CDC` in a pipeline.
4. Create one liquid-clustered table and one partitioned + Z-ORDERed table. Compare them with `DESCRIBE DETAIL`.
5. Optional: trigger a Databricks job from ADF.

**Checkpoint:** Given a source and a latency requirement, can you pick the tool, load method, format and table layout?

---

## Day 4 (Thu 17 Dec): Cleansing, data quality, pipelines and Lakeflow Jobs
**Domains:** Prepare and process data (rest) + Deploy and maintain pipelines and workloads (30–35%), part 1
**Learn paths:** Rest of *Prepare and process data*; first half of *Deploy and maintain data pipelines and workloads* (~6 hr 11 min)

### Morning: cleanse, transform, load and quality (about 3 hrs)
| Topic | What to master |
|---|---|
| Profiling | Data profile in `display()`, `summary()`/`describe()`, checking distributions |
| Data types and cleansing | Choosing column types; duplicates (`dropDuplicates`, `row_number` windows), missing and null values |
| Transforms | Filter/group/aggregate, join/union/intersect/except, denormalise, `PIVOT`/`UNPIVOT`. *You know these. Just practise the PySpark and Databricks SQL syntax.* |
| Load | `MERGE` vs `INSERT` vs append vs `INSERT OVERWRITE`; idempotency |
| Validation checks | **Nullability, cardinality and range checks; data-type checks** (`NOT NULL`, `CHECK` constraints, `try_cast`, expectations) |
| Schema | **Schema enforcement vs schema drift** (`mergeSchema`, Auto Loader evolution modes, rescued data) |
| Pipeline expectations | `EXPECT … ON VIOLATION DROP ROW / FAIL UPDATE`, warn-only; reading the quality metrics |

### Afternoon: pipeline design and Lakeflow Jobs (about 3 hrs)
| Topic | What to master |
|---|---|
| Pipeline design | **Order of operations** (bronze → silver → gold, dependencies, where to put quality gates) |
| Notebook vs declarative pipelines | When to use each; streaming tables vs materialized views; triggered vs continuous; development vs production mode |
| **Notebook pipelines with precedence constraints** | `dbutils.notebook.run` and task dependencies; **run-if** conditions (all succeeded, at least one failed, all done…) |
| Job task logic | Multi-task DAGs, `If/else` and `For each` tasks, job/task parameters, task values |
| Error handling | `try/except`, `dbutils.notebook.exit`, retries, timeouts, failure tasks |
| Job configuration | Creating jobs, **triggers** (schedule/cron, file arrival, table update, continuous), **alerts and notifications**, **automatic restarts** for jobs and pipelines |

### Lab
1. Build a declarative pipeline: Auto Loader → bronze → silver (one `DROP ROW` and one `FAIL UPDATE` expectation) → gold materialized view.
2. Build the same flow as notebooks run by a Lakeflow Job, with run-if conditions, a cleanup task that runs on failure, retries, an email alert and a file-arrival trigger.
3. Send in a file with a changed schema. Watch enforcement reject it, then handle it with schema evolution.

**Checkpoint:** Can you explain when to use a declarative pipeline vs a notebook job, and how each handles failures?

---

## Day 5 (Fri 18 Dec): Deployment lifecycle, monitoring, optimisation and rehearsal
**Domain:** Deploy and maintain pipelines and workloads, part 2
**Learn path:** Rest of *Deploy and maintain data pipelines and workloads*

### Morning: SDLC and Asset Bundles (about 2.5 hrs)
| Topic | Time |
|---|---|
| Git folders, branching, PRs, conflict resolution. *You know this. Just learn the Databricks Git folder workflow.* | 20 min |
| Testing strategy (unit, integration, E2E, UAT). *You know this. Learn pytest for PySpark, Databricks Connect, and where each test level runs.* | 20 min |
| **Databricks Asset Bundles:** `databricks.yml`, targets (dev/staging/prod), variables, resources; `bundle validate / deploy / run`; deploying via **REST API**; CI/CD from GitHub Actions or Azure DevOps with a service principal | 2 hrs, high-yield |

**Lab:** Turn Day 4's pipeline and job into a bundle with dev and prod targets. Deploy it with the CLI, then trigger a run through the REST API.

### Midday: monitor, troubleshoot and optimise (about 2.5 hrs)
| Topic | What to master |
|---|---|
| Consumption | `system.billing.usage`, compute policies, right-sizing, auto-termination |
| Lakeflow Jobs | **Repair run** (re-runs only failed tasks) vs restart vs stop vs run now |
| Spark jobs and notebooks | Resource bottlenecks, tuning, **cluster restart** |
| Performance diagnosis | **Caching, skew, spill, shuffle** using the DAG, Spark UI and query profile; AQE, broadcast hints, salting |
| Delta optimisation | `OPTIMIZE`, `VACUUM`, predictive optimisation |
| Azure Monitor | Diagnostic settings → **Log Analytics** log streaming; **Azure Monitor alerts** |

**Lab:** Run a skewed join, find it in the Spark UI and fix it. Make a job fail and repair it. Run `OPTIMIZE` and `VACUUM`. Stream logs to Log Analytics and create one alert.

### Afternoon: exam rehearsal (about 2 hrs)
1. Retake the **official Practice Assessment** and compare it with your baseline.
2. For each wrong answer, find the matching skill in the outline, re-read that docs page and add the rule to your cheat sheet.
3. Try the **exam sandbox** to get used to the question types (120 minutes, proctored, may include interactive components).

### Weekend before the exam (19–20 Dec, about 2 hours)
Review the cheat sheet, redo the domain you scored lowest on, and confirm your exam booking.

---

## Decision-rule cheat sheet (add to it every day)
- **Scheduled production work:** job compute or serverless jobs, never all-purpose.
- **BI/SQL users:** SQL warehouse (serverless where available).
- **Faster cluster start-up:** pools.
- **Incremental files from cloud storage:** Auto Loader. **Simple, idempotent SQL load:** `COPY INTO`.
- **SaaS or database sources with a managed connector:** Lakeflow Connect. **Orchestration across many Azure services:** Azure Data Factory.
- **New table layout:** liquid clustering. Partition only very large tables on a low-cardinality column.
- **Declarative quality rules and managed streaming:** declarative pipelines with expectations. **Full imperative control:** notebook job.
- **Re-run only the failed tasks:** repair run.
- **Share with another organisation:** Delta Sharing (open sharing for recipients not on Databricks).
- **Masking or filtering across many tables:** ABAC tags and policies. **One table:** row filter or column mask.
- **Unattended authentication:** service principal for jobs and CI/CD; managed identity (Access Connector) for storage.

---

## Key resources
- Exam DP-750 study guide: https://learn.microsoft.com/en-gb/credentials/certifications/resources/study-guides/dp-750
- Certification page (Learn course, practice assessment, sandbox, booking): https://learn.microsoft.com/en-us/credentials/certifications/implementing-data-engineering-solutions-using-azure-databricks/
- Azure Databricks documentation: https://learn.microsoft.com/en-us/azure/databricks/

## Exam facts
- Passing score: 700 · Duration: 120 minutes, proctored · Price: $165 USD (varies by country)
- Mostly generally available features, but **commonly used preview features can appear** (e.g., newer Lakeflow and ABAC capabilities).
- Renewal: annual, through a free online assessment on Microsoft Learn.
- Register with a personal Microsoft account so your exam records stay with you if you change employer.

## MMO relevance
Use MMO-style sample data (landings, vessels, licences) in the labs. The work then doubles as early prototyping for the Databricks Lakehouse option and as preparation for reusing Defra's Databricks-based DASH platform during Alpha.

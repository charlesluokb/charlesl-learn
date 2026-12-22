# Ingestion ladder and Auto Loader modes now solid; federation confusion is a pattern

Lesson 0002 scored 5/6: Charles now picks managed connectors first and predicts Auto Loader schema-evolution modes (`rescue`, `none` default with a schema, `addNewColumns`, string inference). This resolves the Q10 and Q12 misconceptions from [[0003]].
The one miss (Q5) used "managed ingestion connector" for "query in place without copying". With Q4 and Q8 that is three misses on the same cluster: **federation vs sharing vs external locations vs ingestion**. Treat it as one concept gap, not three slips. Lesson 0003 addresses it.

**Logistics:** exam booked 4 Jan 2027 11:00–13:00. Study days: 29–30 Dec, 2–3 Jan. Working Azure Databricks sandbox in a personal Azure tenant, so labs are possible.

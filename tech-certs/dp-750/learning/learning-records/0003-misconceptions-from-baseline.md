# Five wrong confident answers in the baseline

Each was a confident wrong answer, not a gap, so they predict future mistakes:
- **Q4:** chose "storage credential, then external location" for Lakehouse Federation. Confuses *external location* (storage access) with *connection + foreign catalog* (query a remote database).
- **Q8:** chose "Lakehouse Federation" for sharing with a non-Databricks partner. Federation pulls external data *in* for query; Delta Sharing sends data *out*. Open sharing is for recipients without Unity Catalog.
- **Q10:** chose a hand-written notebook to ingest Salesforce. Default instinct is custom code; Databricks says start from the most managed layer (Lakeflow Connect).
- **Q12:** thought Auto Loader quarantines a batch on a new column. Real default: the stream fails with `UnknownFieldException` after updating the schema, and a restart succeeds (verified in the docs).
- **Q15:** chose `FAIL UPDATE` where `DROP ROW` was needed. Mixes up what each expectation action does.

**Implications:** Lesson 0002 targets Q10 and Q12 (ingestion). The Q4/Q8 look-alike trio (federation, sharing, external locations) needs a dedicated compare-and-contrast lesson. Q15 goes into an expectations lesson.

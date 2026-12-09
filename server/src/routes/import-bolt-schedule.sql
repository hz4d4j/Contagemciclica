SET XACT_ABORT ON;

IF OBJECT_ID('dbo.count_schedule_imports', 'U') IS NULL
  CREATE TABLE dbo.count_schedule_imports (
    payload_hash char(64) NOT NULL PRIMARY KEY,
    previous_pending nvarchar(max) NOT NULL,
    imported_at datetime2 NOT NULL DEFAULT SYSUTCDATETIME()
  );

IF EXISTS (SELECT 1 FROM dbo.count_schedule_imports WHERE payload_hash=@hash)
BEGIN
  SELECT CAST(1 AS bit) AS already_imported;
  RETURN;
END;

SELECT * INTO #bases FROM OPENJSON(@payload, '$.bases') WITH (
  id uniqueidentifier, name nvarchar(255)
);
SELECT * INTO #items FROM OPENJSON(@payload, '$.items') WITH (
  id uniqueidentifier, base_id uniqueidentifier, sku nvarchar(255), description nvarchar(500),
  location nvarchar(255), system_qty decimal(18,4), abc_class nvarchar(1), frequency nvarchar(50), last_counted_at date
);
SELECT * INTO #plans FROM OPENJSON(@payload, '$.plans') WITH (
  id uniqueidentifier, base_id uniqueidentifier, item_id uniqueidentifier, scheduled_date date,
  status nvarchar(20), completed_at datetimeoffset, operator_name nvarchar(255)
);
SELECT * INTO #results FROM OPENJSON(@payload, '$.results') WITH (
  id uniqueidentifier, plan_id uniqueidentifier, item_id uniqueidentifier, system_qty decimal(18,4),
  counted_qty decimal(18,4), counted_at datetimeoffset, qad_qty decimal(18,4),
  adjustment nvarchar(3), observation nvarchar(2000)
);
SELECT * INTO #copies FROM OPENJSON(@copies) WITH (
  source_line int, count_date date, pn nvarchar(255), description nvarchar(500), abc nvarchar(1),
  system_mom decimal(18,4), system_qad decimal(18,4), counted_qty decimal(18,4),
  variance_qad decimal(18,4), variance_jfk decimal(18,4), adjustment nvarchar(3), status_note nvarchar(2000)
);

IF (SELECT COUNT(*) FROM #bases) <> @base_count OR (SELECT COUNT(*) FROM #items) <> @item_count
   OR (SELECT COUNT(*) FROM #plans) <> @plan_count OR (SELECT COUNT(*) FROM #results) <> @result_count
   OR (SELECT COUNT(*) FROM #copies) <> @copy_count
  THROW 50000, 'A exportação da programação está incompleta.', 1;

SELECT p.* INTO #previous_pending
FROM count_plans p
WHERE p.status='pending' AND p.scheduled_date >= @replace_from
  AND NOT EXISTS (SELECT 1 FROM #plans s WHERE s.id=p.id);
IF (SELECT COUNT(*) FROM #previous_pending) <> @expected_pending
  THROW 50001, 'A programação pendente mudou desde a preparação da carga.', 1;

INSERT INTO dbo.count_schedule_imports (payload_hash, previous_pending)
VALUES (@hash, (SELECT * FROM #previous_pending FOR JSON PATH, INCLUDE_NULL_VALUES));

DELETE p FROM count_plans p JOIN #previous_pending old ON old.id=p.id;

INSERT INTO count_bases (id, name)
SELECT id, name FROM #bases b WHERE NOT EXISTS (SELECT 1 FROM count_bases WHERE name=b.name);

SELECT b.id AS source_id, c.id AS target_id INTO #base_map
FROM #bases b JOIN count_bases c ON c.name=b.name;

INSERT INTO count_items (id, base_id, sku, description, location, system_qty, abc_class, frequency, last_counted_at)
SELECT i.id, b.target_id, i.sku, COALESCE(i.description,''), COALESCE(i.location,''), COALESCE(i.system_qty,0),
       i.abc_class, i.frequency, i.last_counted_at
FROM #items i JOIN #base_map b ON b.source_id=i.base_id
WHERE NOT EXISTS (SELECT 1 FROM count_items WHERE base_id=b.target_id AND sku=i.sku);

SELECT i.id AS source_id, c.id AS target_id INTO #item_map
FROM #items i JOIN #base_map b ON b.source_id=i.base_id
JOIN count_items c ON c.base_id=b.target_id AND c.sku=i.sku;

INSERT INTO count_plans (id, base_id, item_id, scheduled_date, status, completed_at, operator_name)
SELECT p.id, b.target_id, i.target_id, p.scheduled_date, p.status,
       CAST(SWITCHOFFSET(p.completed_at, '+00:00') AS datetime2), COALESCE(p.operator_name,'')
FROM #plans p JOIN #base_map b ON b.source_id=p.base_id JOIN #item_map i ON i.source_id=p.item_id
WHERE NOT EXISTS (SELECT 1 FROM count_plans WHERE id=p.id);

INSERT INTO count_results (id, plan_id, item_id, system_qty, counted_qty, counted_at, qad_qty, adjustment, observation)
SELECT r.id, r.plan_id, i.target_id, COALESCE(r.system_qty,0), r.counted_qty,
       CAST(SWITCHOFFSET(r.counted_at, '+00:00') AS datetime2), r.qad_qty, r.adjustment, r.observation
FROM #results r JOIN #item_map i ON i.source_id=r.item_id
WHERE NOT EXISTS (SELECT 1 FROM count_results WHERE id=r.id);

IF EXISTS (
  SELECT h.source_line, h.count_date, h.pn, h.description, h.abc, h.system_mom, h.system_qad, h.counted_qty,
         h.variance_qad, h.variance_jfk, h.adjustment, h.status_note
  FROM count_history h JOIN #copies c ON c.source_line=h.source_line
  EXCEPT
  SELECT * FROM #copies
)
  THROW 50002, 'Uma das cópias no histórico foi alterada após a importação.', 1;

IF EXISTS (
  SELECT p.id, b.target_id, i.target_id, p.scheduled_date, p.status,
         CAST(SWITCHOFFSET(p.completed_at, '+00:00') AS datetime2(3)), COALESCE(p.operator_name,'')
  FROM #plans p JOIN #base_map b ON b.source_id=p.base_id JOIN #item_map i ON i.source_id=p.item_id
  EXCEPT
  SELECT c.id, c.base_id, c.item_id, c.scheduled_date, c.status, CAST(c.completed_at AS datetime2(3)), c.operator_name
  FROM count_plans c JOIN #plans p ON p.id=c.id
)
  THROW 50003, 'A programação no destino não corresponde à exportação.', 1;

IF (SELECT COUNT(*) FROM #item_map) <> @item_count
  OR (SELECT COUNT(*) FROM count_plans c JOIN #plans p ON p.id=c.id) <> @plan_count
  OR (SELECT COUNT(*) FROM count_results r JOIN #results s ON s.id=r.id) <> @result_count
  THROW 50004, 'As quantidades gravadas não correspondem à exportação.', 1;

IF EXISTS (
  SELECT scheduled_date FROM count_plans
  WHERE scheduled_date >= @replace_from
  GROUP BY scheduled_date HAVING COUNT(*) > 2
)
  THROW 50005, 'A importação ultrapassaria o limite diário de contagens futuras.', 1;

DELETE h FROM count_history h JOIN #copies c ON c.source_line=h.source_line;
DECLARE @removed int = @@ROWCOUNT;

SELECT (SELECT COUNT(*) FROM count_plans c JOIN #plans p ON p.id=c.id WHERE c.status='pending') AS pending,
       (SELECT COUNT(*) FROM count_plans c JOIN #plans p ON p.id=c.id WHERE c.status='completed') AS completed,
       (SELECT COUNT(*) FROM count_history) AS imported_history,
       @removed AS duplicate_copies_replaced;

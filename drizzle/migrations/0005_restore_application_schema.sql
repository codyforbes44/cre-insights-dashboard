DO $recovery$
DECLARE
  staged_sql text;
BEGIN
  SELECT content INTO staged_sql
  FROM net._http_response
  WHERE id = 5 AND status_code = 200;

  IF staged_sql IS NULL OR length(staged_sql) < 360000 THEN
    RAISE EXCEPTION 'Recovered schema response is missing or incomplete';
  END IF;

  EXECUTE staged_sql;
END
$recovery$;
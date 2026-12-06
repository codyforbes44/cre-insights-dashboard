DO $grants$
DECLARE
  object_name text;
BEGIN
  FOR object_name IN
    SELECT c.relname
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p', 'v', 'm', 'f')
  LOOP
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.%I TO authenticated', object_name);
    EXECUTE format('GRANT ALL ON TABLE public.%I TO service_role', object_name);
  END LOOP;

  FOR object_name IN
    SELECT DISTINCT tablename FROM pg_policies
    WHERE schemaname = 'public' AND roles @> ARRAY['anon']::name[]
  LOOP
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.%I TO anon', object_name);
  END LOOP;

  FOR object_name IN
    SELECT table_name FROM information_schema.views
    WHERE table_schema = 'public' AND table_name LIKE 'public\_%' ESCAPE '\'
  LOOP
    EXECUTE format('GRANT SELECT ON TABLE public.%I TO anon', object_name);
  END LOOP;
END
$grants$;
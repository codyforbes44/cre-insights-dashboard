SELECT net.http_get(
  'https://fhxipmihptfzqmtfhsmv.supabase.co/functions/v1/public-asset?bucket=page-assets&path=recovery%2Fschema-9f27c4a6-20261206.sql&v=4',
  '{}'::jsonb,
  '{}'::jsonb,
  10000
);
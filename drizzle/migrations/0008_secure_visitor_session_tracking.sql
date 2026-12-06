CREATE OR REPLACE FUNCTION public.track_visitor_session(
  p_session_id text,
  p_visitor_id text,
  p_started_at timestamptz DEFAULT now(),
  p_duration_seconds integer DEFAULT 0,
  p_organization_id uuid DEFAULT null,
  p_source text DEFAULT 'Direct',
  p_device_type text DEFAULT null,
  p_country text DEFAULT 'US'
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $function$
DECLARE
  v_page_count integer;
BEGIN
  IF p_session_id IS NULL OR p_visitor_id IS NULL OR length(p_session_id) > 200 OR length(p_visitor_id) > 200 THEN
    RAISE EXCEPTION 'Invalid visitor session';
  END IF;

  SELECT count(*) INTO v_page_count FROM public.page_views WHERE session_id = p_session_id;

  INSERT INTO public.visitor_sessions (
    session_id, visitor_id, organization_id, started_at, ended_at,
    duration_seconds, page_count, source, device_type, country, bounced
  ) VALUES (
    p_session_id, p_visitor_id, p_organization_id, p_started_at, now(),
    GREATEST(COALESCE(p_duration_seconds, 0), 0), v_page_count,
    left(COALESCE(p_source, 'Direct'), 100), left(p_device_type, 20), left(p_country, 2),
    v_page_count <= 1 AND COALESCE(p_duration_seconds, 0) < 30
  )
  ON CONFLICT (session_id) DO UPDATE SET
    ended_at = now(),
    duration_seconds = GREATEST(COALESCE(p_duration_seconds, 0), 0),
    page_count = EXCLUDED.page_count,
    bounced = EXCLUDED.bounced,
    organization_id = COALESCE(public.visitor_sessions.organization_id, EXCLUDED.organization_id);
END
$function$;

REVOKE EXECUTE ON FUNCTION public.track_visitor_session(text, text, timestamptz, integer, uuid, text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.track_visitor_session(text, text, timestamptz, integer, uuid, text, text, text) TO anon, authenticated, service_role;
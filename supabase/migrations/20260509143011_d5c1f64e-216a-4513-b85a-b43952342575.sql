
-- 1. visitor_sessions: drop anonymous read/update
DROP POLICY IF EXISTS "Allow anonymous session read" ON public.visitor_sessions;
DROP POLICY IF EXISTS "Allow anonymous session update" ON public.visitor_sessions;

-- Replace broken service-role check
DROP POLICY IF EXISTS "Service role can manage visitor sessions" ON public.visitor_sessions;
CREATE POLICY "Service role can manage visitor sessions"
ON public.visitor_sessions
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- 2. newsletter_subscribers: drop anonymous UPDATE
DROP POLICY IF EXISTS "Allow re-subscription updates" ON public.newsletter_subscribers;

-- 3. platforms: drop public SELECT, replace with authenticated org-scoped
DROP POLICY IF EXISTS "Anyone can view platforms" ON public.platforms;
CREATE POLICY "Authenticated org members can view platforms"
ON public.platforms
FOR SELECT
TO authenticated
USING (
  organization_id IS NULL
  OR organization_id = get_user_organization_id()
  OR is_super_admin(auth.uid())
);

-- 4. social_platform_connections: restrict SELECT to admins only
DROP POLICY IF EXISTS "Org members can view connections" ON public.social_platform_connections;
CREATE POLICY "Org admins can view connections"
ON public.social_platform_connections
FOR SELECT
TO authenticated
USING (
  (organization_id = get_user_organization_id()
    AND (has_role(auth.uid(), 'admin'::app_role) OR is_super_admin(auth.uid())))
);

-- Replace broken service-role check on social_platform_connections
DROP POLICY IF EXISTS "Service role full access connections" ON public.social_platform_connections;
CREATE POLICY "Service role full access connections"
ON public.social_platform_connections
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- 5. Fix broken service-role JWT check pattern on social_* tables
DO $$
DECLARE
  rec record;
BEGIN
  FOR rec IN
    SELECT schemaname, tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename IN ('social_interactions', 'social_responses', 'social_engagement_metrics', 'social_response_templates')
      AND (qual LIKE '%auth.jwt() ->> ''role''%' OR with_check LIKE '%auth.jwt() ->> ''role''%')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', rec.policyname, rec.tablename);
    EXECUTE format(
      'CREATE POLICY %I ON public.%I FOR ALL TO service_role USING (true) WITH CHECK (true)',
      rec.policyname, rec.tablename
    );
  END LOOP;
END $$;

-- 6. is_super_admin: remove hardcoded email backdoor
CREATE OR REPLACE FUNCTION public.is_super_admin(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = _user_id
      AND role = 'super_admin'::app_role
  )
$function$;

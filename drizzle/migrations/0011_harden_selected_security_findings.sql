REVOKE EXECUTE ON FUNCTION public.check_usage_limit(uuid, text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.increment_usage(uuid, text, int4) FROM PUBLIC, anon, authenticated;
ALTER FUNCTION public.user_belongs_to_organization(uuid) SET search_path = public;

-- authenticated-only reads/writes
DROP POLICY IF EXISTS "Only authenticated users can read page views" ON public.page_views;
DROP POLICY IF EXISTS "Only authenticated users can read visitor sessions" ON public.visitor_sessions;
DROP POLICY IF EXISTS "Authenticated users can view recruiters" ON public.recruiters;
CREATE POLICY "Org members can view recruiters in their org" ON public.recruiters FOR SELECT TO authenticated
  USING (organization_id = public.get_user_organization_id() OR public.is_super_admin(auth.uid()));

DROP POLICY IF EXISTS "Authenticated users can delete platforms" ON public.platforms;
DROP POLICY IF EXISTS "Authenticated users can update platforms" ON public.platforms;
DROP POLICY IF EXISTS "Authenticated users can create platforms" ON public.platforms;
CREATE POLICY "Org admins can create platforms" ON public.platforms FOR INSERT TO authenticated
  WITH CHECK (public.is_super_admin(auth.uid()) OR (public.has_role(auth.uid(),'admin') AND organization_id = public.get_user_organization_id()));
CREATE POLICY "Org admins can update platforms" ON public.platforms FOR UPDATE TO authenticated
  USING (public.is_super_admin(auth.uid()) OR (public.has_role(auth.uid(),'admin') AND organization_id = public.get_user_organization_id()))
  WITH CHECK (public.is_super_admin(auth.uid()) OR (public.has_role(auth.uid(),'admin') AND organization_id = public.get_user_organization_id()));
CREATE POLICY "Org admins can delete platforms" ON public.platforms FOR DELETE TO authenticated
  USING (public.is_super_admin(auth.uid()) OR (public.has_role(auth.uid(),'admin') AND organization_id = public.get_user_organization_id()));

DROP POLICY IF EXISTS "Authenticated users can create short links" ON public.job_short_links;
CREATE POLICY "Users can create their own short links" ON public.job_short_links FOR INSERT TO authenticated
  WITH CHECK (created_by = auth.uid());

-- public tracking: keep but constrain
DROP POLICY IF EXISTS "Allow anonymous page view tracking" ON public.page_views;
CREATE POLICY "Visitors can record page views" ON public.page_views FOR INSERT TO anon, authenticated
  WITH CHECK (length(visitor_id) BETWEEN 1 AND 200 AND length(session_id) BETWEEN 1 AND 200 AND length(page_path) BETWEEN 1 AND 2048);
DROP POLICY IF EXISTS "Allow anonymous session tracking" ON public.visitor_sessions;
DROP POLICY IF EXISTS "Anyone can log simulation events" ON public.simulation_events;
CREATE POLICY "Visitors can log simulation events" ON public.simulation_events FOR INSERT TO anon, authenticated
  WITH CHECK (length(session_id) BETWEEN 1 AND 200 AND length(event_type) BETWEEN 1 AND 100);
DROP POLICY IF EXISTS "Anyone can join the waitlist" ON public.international_waitlist;
CREATE POLICY "Visitors can join the waitlist" ON public.international_waitlist FOR INSERT TO anon, authenticated
  WITH CHECK (length(email) BETWEEN 3 AND 320 AND email LIKE '%@%');

-- server-only writes
DROP POLICY IF EXISTS "System can insert PII access logs" ON public.pii_access_logs;
CREATE POLICY "Users log their own PII access" ON public.pii_access_logs FOR INSERT TO authenticated WITH CHECK (user_id = auth.uid());
DROP POLICY IF EXISTS "System can insert sync logs" ON public.ats_sync_logs;
DROP POLICY IF EXISTS "Service role can insert feed quality alerts" ON public.feed_quality_alerts;
DROP POLICY IF EXISTS "System can insert logs" ON public.client_webhook_logs;
DROP POLICY IF EXISTS "Service role can insert feed sync logs" ON public.feed_sync_logs;
DROP POLICY IF EXISTS "Service role can insert feed logs" ON public.feed_access_logs;
DROP POLICY IF EXISTS "System can insert webhook logs" ON public.tenstreet_webhook_logs;
DROP POLICY IF EXISTS "Service role can insert contact submissions" ON public.contact_submissions;
DROP POLICY IF EXISTS "Anyone can subscribe to newsletter" ON public.newsletter_subscribers;
DROP POLICY IF EXISTS "System can insert audio" ON public.elevenlabs_audio;
DROP POLICY IF EXISTS "System can insert transcripts" ON public.elevenlabs_transcripts;

DROP POLICY IF EXISTS "Authenticated users can insert scheduled callbacks" ON public.scheduled_callbacks;
CREATE POLICY "Org admins can insert scheduled callbacks" ON public.scheduled_callbacks FOR INSERT TO authenticated
  WITH CHECK (public.is_super_admin(auth.uid()) OR recruiter_user_id = auth.uid() OR (public.has_role(auth.uid(),'admin') AND organization_id = public.get_user_organization_id()));

DROP POLICY IF EXISTS "System can update BGC requests" ON public.background_check_requests;
CREATE POLICY "Org members can update their org BGC requests" ON public.background_check_requests FOR UPDATE TO authenticated
  USING (organization_id = public.get_user_organization_id() OR public.is_super_admin(auth.uid()))
  WITH CHECK (organization_id = public.get_user_organization_id() OR public.is_super_admin(auth.uid()));

DROP POLICY IF EXISTS "System can update outbound calls" ON public.outbound_calls;
CREATE POLICY "Org admins can update outbound calls in their org" ON public.outbound_calls FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(),'admin') AND organization_id = public.get_user_organization_id())
  WITH CHECK (public.has_role(auth.uid(),'admin') AND organization_id = public.get_user_organization_id());

DROP POLICY IF EXISTS "industry_templates_read_all" ON public.industry_templates;
CREATE POLICY "Admins can read industry templates" ON public.industry_templates FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(),'admin') OR public.is_super_admin(auth.uid()));
DROP POLICY IF EXISTS "authenticated_read_rate_limit_config" ON public.rate_limit_config;

-- storage
DROP POLICY IF EXISTS "Authenticated users can upload to page-assets" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can update page-assets" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can delete from page-assets" ON storage.objects;
CREATE POLICY "Super admins manage page-assets" ON storage.objects FOR ALL TO authenticated
  USING (bucket_id = 'page-assets' AND public.is_super_admin(auth.uid()))
  WITH CHECK (bucket_id = 'page-assets' AND public.is_super_admin(auth.uid()));

DROP POLICY IF EXISTS "Authenticated users can upload client logos" ON storage.objects;
DROP POLICY IF EXISTS "Org users can update their client logos" ON storage.objects;
DROP POLICY IF EXISTS "Org users can delete their client logos" ON storage.objects;
CREATE POLICY "Org admins manage their client logos" ON storage.objects FOR ALL TO authenticated
  USING (bucket_id = 'client-logos' AND (public.is_super_admin(auth.uid()) OR (public.has_role(auth.uid(),'admin') AND EXISTS (
    SELECT 1 FROM public.clients c WHERE c.id::text = left(storage.objects.name, 36) AND c.organization_id = public.get_user_organization_id()))))
  WITH CHECK (bucket_id = 'client-logos' AND (public.is_super_admin(auth.uid()) OR (public.has_role(auth.uid(),'admin') AND EXISTS (
    SELECT 1 FROM public.clients c WHERE c.id::text = left(storage.objects.name, 36) AND c.organization_id = public.get_user_organization_id()))));

DROP POLICY IF EXISTS "Authenticated users can view organization logos" ON storage.objects;
CREATE POLICY "Org members can view their organization logos" ON storage.objects FOR SELECT TO authenticated
  USING (bucket_id = 'organization-logos' AND (
    (storage.foldername(name))[1] = public.get_user_organization_id()::text
    OR (storage.foldername(name))[1] = (SELECT o.slug FROM public.organizations o WHERE o.id = public.get_user_organization_id())));
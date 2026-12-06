import { getServiceClient } from '../_shared/supabase-client.ts';

const ALLOWED_BUCKETS = new Set(['organization-logos', 'client-logos', 'page-assets']);
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { headers: corsHeaders });
  }
  if (req.method !== 'GET') {
    return new Response('Method not allowed', { status: 405, headers: corsHeaders });
  }

  const url = new URL(req.url);
  const bucket = url.searchParams.get('bucket') || '';
  const path = url.searchParams.get('path') || '';

  if (!ALLOWED_BUCKETS.has(bucket) || !path || path.length > 1024 || path.startsWith('/') || path.includes('..') || path.startsWith('recovery/')) {
    return new Response('Invalid asset', { status: 400, headers: corsHeaders });
  }

  const supabase = getServiceClient();
  const { data, error } = await supabase.storage.from(bucket).download(path);
  if (error || !data) {
    return new Response('Asset not found', { status: 404, headers: corsHeaders });
  }

  return new Response(await data.arrayBuffer(), {
    status: 200,
    headers: {
      ...corsHeaders,
      'Content-Type': data.type || 'application/octet-stream',
      'Cache-Control': 'public, max-age=31536000, immutable',
      'X-Content-Type-Options': 'nosniff',
      'Content-Security-Policy': "default-src 'none'; sandbox",
    },
  });
});

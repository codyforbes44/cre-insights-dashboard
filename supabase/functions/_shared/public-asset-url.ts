export function getPublicAssetUrl(bucket: string, path: string): string {
  const baseUrl = Deno.env.get('SUPABASE_URL') || '';
  if (!baseUrl) throw new Error('SUPABASE_URL is not configured');
  return `${baseUrl}/functions/v1/public-asset?bucket=${encodeURIComponent(bucket)}&path=${encodeURIComponent(path)}`;
}

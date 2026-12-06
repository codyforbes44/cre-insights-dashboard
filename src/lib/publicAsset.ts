export function getPublicAssetUrl(bucket: string, path: string): string {
  const baseUrl = import.meta.env.VITE_SUPABASE_URL as string;
  return `${baseUrl}/functions/v1/public-asset?bucket=${encodeURIComponent(bucket)}&path=${encodeURIComponent(path)}`;
}

export function getAssetPathFromUrl(assetUrl: string, bucket: string): string | null {
  try {
    const url = new URL(assetUrl);
    const proxyPath = url.searchParams.get('path');
    if (proxyPath) return proxyPath;

    const legacyMarker = `/storage/v1/object/public/${bucket}/`;
    const markerIndex = url.pathname.indexOf(legacyMarker);
    if (markerIndex >= 0) {
      return decodeURIComponent(url.pathname.slice(markerIndex + legacyMarker.length));
    }
  } catch {
    return null;
  }
  return null;
}

import type { SupabaseClient } from '@supabase/supabase-js';
import { supabase as cloudSupabase } from './client';
import type { Database } from './legacy-types';

/**
 * Typed view of the existing application schema.
 *
 * Lovable Cloud was connected with an empty database, so its generated types
 * do not yet describe the tables this existing app uses. Keep runtime access
 * on the generated Cloud client while retaining the last known schema types
 * until the application schema is migrated and types can be regenerated.
 */
export const supabase = cloudSupabase as unknown as SupabaseClient<Database>;

// Public browser client for GHAZALA.
// This key is intentionally a Supabase publishable key. Never place service_role/secret keys here.
import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.120.1/+esm";

export const supabase = createClient(
  "https://febcaompqtklccrkfmrp.supabase.co",
  "sb_publishable_b4fJPGrx3S1Z0ep-GCZtpA_TyLd5eAn",
  {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true
    }
  }
);

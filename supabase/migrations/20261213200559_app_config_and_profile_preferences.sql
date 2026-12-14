-- App version config (for soft update prompts) + user_profiles.preferences (cloud sync for personal priorities & thresholds)
-- Follows G-018: explicit RLS + explicit GRANTs.

CREATE TABLE IF NOT EXISTS public.app_config (
  key TEXT PRIMARY KEY,
  value JSONB NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.app_config ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "app_config_public_read" ON public.app_config;
CREATE POLICY "app_config_public_read" ON public.app_config
  FOR SELECT TO anon, authenticated
  USING (true);

GRANT SELECT ON public.app_config TO anon, authenticated;
GRANT ALL ON public.app_config TO service_role;

INSERT INTO public.app_config (key, value) VALUES
  ('min_recommended_version', '"1.5.7"'::jsonb),
  ('latest_version', '"1.5.7"'::jsonb)
ON CONFLICT (key) DO NOTHING;

ALTER TABLE public.user_profiles
  ADD COLUMN IF NOT EXISTS preferences JSONB NOT NULL DEFAULT '{}'::jsonb;

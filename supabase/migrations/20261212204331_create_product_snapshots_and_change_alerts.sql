CREATE TABLE IF NOT EXISTS public.product_snapshots (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  barcode text NOT NULL,
  taken_at timestamptz NOT NULL DEFAULT now(),
  ingredients_text text,
  sugars numeric,
  salt numeric,
  saturated_fat numeric,
  additives_tags text[] NOT NULL DEFAULT '{}',
  allergens_tags text[] NOT NULL DEFAULT '{}',
  source text NOT NULL DEFAULT 'Open Food Facts',
  UNIQUE (user_id, barcode)
);

ALTER TABLE public.product_snapshots ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "users_manage_own_product_snapshots" ON public.product_snapshots;
CREATE POLICY "users_manage_own_product_snapshots"
  ON public.product_snapshots
  FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.ingredient_change_alerts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  barcode text NOT NULL,
  detected_at timestamptz NOT NULL DEFAULT now(),
  changes jsonb NOT NULL DEFAULT '[]'::jsonb,
  source text NOT NULL DEFAULT 'Open Food Facts',
  verification_status text NOT NULL DEFAULT 'unverified' CHECK (verification_status IN ('unverified', 'verified')),
  acknowledged boolean NOT NULL DEFAULT false
);

CREATE INDEX IF NOT EXISTS idx_ingredient_change_alerts_user_barcode
  ON public.ingredient_change_alerts (user_id, barcode, detected_at DESC);

ALTER TABLE public.ingredient_change_alerts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "users_read_ack_own_ingredient_change_alerts" ON public.ingredient_change_alerts;
CREATE POLICY "users_read_ack_own_ingredient_change_alerts"
  ON public.ingredient_change_alerts
  FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "users_update_own_ingredient_change_alerts" ON public.ingredient_change_alerts;
CREATE POLICY "users_update_own_ingredient_change_alerts"
  ON public.ingredient_change_alerts
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- The list is a public government announcement. Guests scan as `anon` and had
-- no SELECT policy, so they never saw a counterfeit warning.
drop policy if exists "Guests can read counterfeit list" on public.counterfeit_products;
create policy "Guests can read counterfeit list"
  on public.counterfeit_products for select
  to anon using (true);

grant select on table public.counterfeit_products to anon;

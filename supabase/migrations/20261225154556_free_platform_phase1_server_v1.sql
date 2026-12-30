-- FırınNet Ücretsiz Platform — Aşama 1 (YALNIZ SUNUCU, ADDITIVE / GERİ ALINABİLİR)
-- Kaynak: supabase/migrations/20261225090000_free_platform_phase1_server_v1.sql
-- Geri dönüş: supabase/rollbacks/20261225090000_free_platform_phase1_server_v1_down.sql

create or replace function public.current_business_plan(p_owner_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  -- Ücretsiz platform: abonelik/promo/lansman dönemi plan belirlemez.
  select 'premium'::text;
$$;

create or replace function public.effective_supplier_plan(p_owner_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select 'premium'::text;
$$;

create or replace function public.has_business_feature(
  p_owner_id uuid,
  p_feature text
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- Şube, bayi şoför operasyonu, borç-gider: herkese açık.
  select true;
$$;

create or replace function public.can_add_dealer(p_owner_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select true;
$$;

create or replace function public.can_add_recipe(p_owner_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- Reçete sayısı sınırı yok.
  select true;
$$;

create or replace function public.supplier_product_limit(p_owner_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select -1;
$$;

create or replace function public.supplier_campaign_limit(p_owner_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select -1;
$$;

create or replace function public.supplier_monthly_reply_limit(p_owner_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select -1;
$$;

create or replace function public.can_add_b2b_product(p_owner_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select true;
$$;

create or replace function public.can_add_b2b_campaign(p_owner_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select true;
$$;

create or replace function public.can_reply_b2b_quote(p_owner_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- Aylık teklif cevabı kotası yok. Talebin cevap kabul edip etmediği
  -- (b2b_request_accepts_reply) politikada ayrıca kontrol edilir.
  select true;
$$;

create or replace function public.is_listing_payment_enabled()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select false;
$$;

create or replace function public.get_listing_fee_amount_cents(
  p_owner_id uuid,
  p_listing_type text
)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select 0;
$$;

select set_config('app.listing_fee_admin', 'on', false);
update public.job_offer_posts
  set fee_status = 'waived', fee_required = false, fee_amount_cents = 0
  where fee_status = 'pending';
update public.market_listings
  set fee_status = 'waived', fee_required = false, fee_amount_cents = 0
  where fee_status = 'pending';
select set_config('app.listing_fee_admin', 'off', false);

drop policy if exists job_offer_posts_select_active_or_own
  on public.job_offer_posts;
create policy job_offer_posts_select_active_or_own on public.job_offer_posts
  for select
  using (
    ((is_active = true)
      and (expires_at is null or expires_at > now()))
    or (owner_id = auth.uid())
  );

drop policy if exists market_listings_select_active_or_own
  on public.market_listings;
create policy market_listings_select_active_or_own on public.market_listings
  for select
  using (
    ((status = 'active')
      and (is_deleted = false)
      and (expires_at is null or expires_at > now()))
    or (owner_id = auth.uid())
  );

create or replace function public.my_entitlement()
returns table (
  plan text,
  effective_plan text,
  is_trial_active boolean,
  trial_started_at timestamptz,
  trial_ends_at timestamptz,
  days_left integer,
  recipe_limit integer,
  dealer_limit integer,
  can_use_branches boolean,
  can_use_debt_expense boolean,
  can_use_dealer_driver_ops boolean,
  supplier_effective_plan text,
  supplier_product_limit integer,
  supplier_campaign_limit integer,
  supplier_monthly_reply_limit integer,
  supplier_can_add_product boolean,
  supplier_can_add_campaign boolean,
  supplier_can_reply_quote boolean,
  supplier_listing_fee_exempt boolean,
  promo_status text,
  promo_started_at timestamptz,
  promo_expires_at timestamptz,
  can_start_promo boolean,
  supplier_launch_free_active boolean,
  supplier_launch_free_until timestamptz,
  subscription_purchase_allowed boolean,
  free_period_active boolean,
  free_period_started_at timestamptz,
  free_period_ends_at timestamptz,
  free_period_days_left integer,
  launch_price_until timestamptz,
  individual_free_until timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    coalesce(e.plan, 'free'),
    'premium'::text,
    false,
    null::timestamptz,
    null::timestamptz,
    0,
    -1,
    -1,
    true,
    true,
    true,
    'premium'::text,
    -1,
    -1,
    -1,
    true,
    true,
    true,
    true,
    'not_started'::text,
    null::timestamptz,
    null::timestamptz,
    false,
    false,
    null::timestamptz,
    false,
    false,
    null::timestamptz,
    null::timestamptz,
    0,
    null::timestamptz,
    null::timestamptz
  from (select auth.uid() as id) x
  left join public.user_entitlements e on e.owner_id = x.id;
$$;

create or replace function public.enqueue_supplier_launch_reminders()
returns integer
language sql
security definer
set search_path = ''
as $$
  select 0;
$$;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    if exists (select 1 from cron.job
               where jobname = 'supplier-launch-reminders') then
      perform cron.unschedule('supplier-launch-reminders');
    end if;
  end if;
end
$$;
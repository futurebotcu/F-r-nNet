-- GERİ DÖNÜŞ: 20261225090000_free_platform_phase1_server_v1
--
-- Aşama 1 öncesi CANLI tanımlar (2026-12-25, pg_get_functiondef /
-- pg_policies / cron.job çıktılarından birebir). Çalıştırılınca ücret
-- kapıları, lansman dönemleri, ilan SELECT politikaları ve tedarikçi
-- hatırlatma cron'u eski haline döner. Veri değiştirmez (Aşama 1'in
-- pending→waived güncellemesi 0 satır etkilemişti; geri alınacak veri yok).
-- CREATE OR REPLACE ACL'yi korur; yetkiler Aşama 1'de değişmemişti.

CREATE OR REPLACE FUNCTION public.current_business_plan(p_owner_id uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case
    when coalesce(e.plan, 'free') in ('premium', 'pro')
      and (e.current_period_ends_at is null or e.current_period_ends_at > now())
      then 'premium'
    when e.promo_status = 'active' and e.promo_expires_at > now()
      then 'premium'
    when public.is_commercial_launch_free_active(x.id)
      then 'premium'
    else 'free'
  end
  from (select p_owner_id as id) x
  left join public.user_entitlements e on e.owner_id = x.id;
$function$;

CREATE OR REPLACE FUNCTION public.effective_supplier_plan(p_owner_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_acct text;
begin
  if public.is_supplier_launch_free_active(p_owner_id) then
    return 'premium';
  end if;
  select account_type into v_acct
  from public.profiles where id = p_owner_id;
  if v_acct = 'wholesaler' then
    -- Kampanya dışında yalnız ödenmiş abonelik; kişisel promo sayılmaz.
    return public.paid_business_plan(p_owner_id);
  end if;
  return public.current_business_plan(p_owner_id);
end;
$function$;

CREATE OR REPLACE FUNCTION public.has_business_feature(p_owner_id uuid, p_feature text)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_acct text;
  v_plan text;
begin
  select account_type into v_acct from public.profiles where id = p_owner_id;
  if v_acct is distinct from 'commercial' then
    return true;
  end if;
  v_plan := public.current_business_plan(p_owner_id);
  return case p_feature
    when 'branches' then v_plan = 'premium'
    when 'dealer_driver_ops' then v_plan = 'premium'
    when 'debt_expense' then v_plan = 'premium'
    else false
  end;
end;
$function$;

CREATE OR REPLACE FUNCTION public.can_add_dealer(p_owner_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_acct text;
begin
  select account_type into v_acct from public.profiles where id = p_owner_id;
  if v_acct is distinct from 'commercial' then return true; end if;
  return public.current_business_plan(p_owner_id) = 'premium';
end;
$function$;

CREATE OR REPLACE FUNCTION public.can_add_recipe(p_owner_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_acct text;
  v_count int;
begin
  select account_type into v_acct from public.profiles where id = p_owner_id;
  if v_acct is distinct from 'commercial' then return true; end if;
  if public.current_business_plan(p_owner_id) = 'premium' then return true; end if;
  select count(*) into v_count
    from public.recipe_calculations where owner_id = p_owner_id;
  return v_count < 5;
end;
$function$;

CREATE OR REPLACE FUNCTION public.supplier_product_limit(p_owner_id uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case public.effective_supplier_plan(p_owner_id)
    when 'premium' then -1 else 1 end;
$function$;

CREATE OR REPLACE FUNCTION public.supplier_campaign_limit(p_owner_id uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case public.effective_supplier_plan(p_owner_id)
    when 'premium' then -1 else 0 end;
$function$;

CREATE OR REPLACE FUNCTION public.supplier_monthly_reply_limit(p_owner_id uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case public.effective_supplier_plan(p_owner_id)
    when 'premium' then -1 else 3 end;
$function$;

CREATE OR REPLACE FUNCTION public.can_add_b2b_product(p_owner_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_limit int; v_count int;
begin
  v_limit := public.supplier_product_limit(p_owner_id);
  if v_limit < 0 then return true; end if;
  select count(*) into v_count from public.b2b_products p
  join public.b2b_supplier_shops s on s.id = p.shop_id
  where s.owner_id = p_owner_id;
  return v_count < v_limit;
end;
$function$;

CREATE OR REPLACE FUNCTION public.can_add_b2b_campaign(p_owner_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_limit int; v_count int; v_today date;
begin
  v_limit := public.supplier_campaign_limit(p_owner_id);
  if v_limit < 0 then return true; end if;
  if v_limit = 0 then return false; end if;
  v_today := (now() at time zone 'Europe/Istanbul')::date;
  select count(*) into v_count from public.b2b_campaigns c
  join public.b2b_supplier_shops s on s.id = c.shop_id
  where s.owner_id = p_owner_id and c.published = true
    and (c.valid_until is null or c.valid_until >= v_today);
  return v_count < v_limit;
end;
$function$;

CREATE OR REPLACE FUNCTION public.can_reply_b2b_quote(p_owner_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_limit int; v_count int; v_month_start timestamptz;
begin
  v_limit := public.supplier_monthly_reply_limit(p_owner_id);
  if v_limit < 0 then return true; end if;
  v_month_start := (date_trunc('month', (now() at time zone 'Europe/Istanbul')))
    at time zone 'Europe/Istanbul';
  select count(*) into v_count from public.b2b_quote_replies r
  join public.b2b_supplier_shops s on s.id = r.supplier_shop_id
  where s.owner_id = p_owner_id and r.created_at >= v_month_start;
  return v_count < v_limit;
end;
$function$;

CREATE OR REPLACE FUNCTION public.is_listing_payment_enabled()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select public.app_config_bool('listing_payments_enabled', false)
    and now() >= public.app_config_timestamptz(
      'listing_free_until',
      'infinity'::timestamptz
    );
$function$;

CREATE OR REPLACE FUNCTION public.get_listing_fee_amount_cents(p_owner_id uuid, p_listing_type text)
 RETURNS integer
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if p_listing_type = 'job_seek' then return 0; end if;
  if not public.is_listing_payment_enabled() then return 0; end if;
  return 5000;
end;
$function$;

drop policy if exists job_offer_posts_select_active_or_own on public.job_offer_posts;
create policy job_offer_posts_select_active_or_own on public.job_offer_posts
  for select
  using (
    ((is_active = true)
      and (fee_status <> 'pending')
      and (expires_at is null or expires_at > now()))
    or (owner_id = auth.uid())
  );

drop policy if exists market_listings_select_active_or_own on public.market_listings;
create policy market_listings_select_active_or_own on public.market_listings
  for select
  using (
    ((status = 'active')
      and (is_deleted = false)
      and (fee_status <> 'pending')
      and (expires_at is null or expires_at > now()))
    or (owner_id = auth.uid())
  );

CREATE OR REPLACE FUNCTION public.my_entitlement()
 RETURNS TABLE(plan text, effective_plan text, is_trial_active boolean, trial_started_at timestamp with time zone, trial_ends_at timestamp with time zone, days_left integer, recipe_limit integer, dealer_limit integer, can_use_branches boolean, can_use_debt_expense boolean, can_use_dealer_driver_ops boolean, supplier_effective_plan text, supplier_product_limit integer, supplier_campaign_limit integer, supplier_monthly_reply_limit integer, supplier_can_add_product boolean, supplier_can_add_campaign boolean, supplier_can_reply_quote boolean, supplier_listing_fee_exempt boolean, promo_status text, promo_started_at timestamp with time zone, promo_expires_at timestamp with time zone, can_start_promo boolean, supplier_launch_free_active boolean, supplier_launch_free_until timestamp with time zone, subscription_purchase_allowed boolean, free_period_active boolean, free_period_started_at timestamp with time zone, free_period_ends_at timestamp with time zone, free_period_days_left integer, launch_price_until timestamp with time zone, individual_free_until timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with me as (
    select
      public.current_business_plan(auth.uid()) as eff,
      e.plan as actual,
      e.promo_status,
      e.promo_started_at,
      e.promo_expires_at,
      p.account_type as acct
    from (select auth.uid() as id) x
    left join public.user_entitlements e on e.owner_id = x.id
    left join public.profiles p on p.id = x.id
  )
  select
    coalesce(me.actual, 'free'),
    me.eff,
    (me.promo_status = 'active' and me.promo_expires_at > now()),
    me.promo_started_at,
    me.promo_expires_at,
    case when me.promo_status = 'active' and me.promo_expires_at > now()
      then ceil(extract(epoch from (me.promo_expires_at - now())) / 86400.0)::int
      else 0 end,
    case me.eff when 'premium' then -1 else 5 end,
    case me.eff when 'premium' then -1 else 0 end,
    public.has_business_feature(auth.uid(), 'branches'),
    public.has_business_feature(auth.uid(), 'debt_expense'),
    public.has_business_feature(auth.uid(), 'dealer_driver_ops'),
    public.effective_supplier_plan(auth.uid()),
    public.supplier_product_limit(auth.uid()),
    public.supplier_campaign_limit(auth.uid()),
    public.supplier_monthly_reply_limit(auth.uid()),
    public.can_add_b2b_product(auth.uid()),
    public.can_add_b2b_campaign(auth.uid()),
    public.can_reply_b2b_quote(auth.uid()),
    (me.acct = 'wholesaler'
      and public.effective_supplier_plan(auth.uid()) = 'premium'),
    coalesce(me.promo_status, 'not_started'),
    me.promo_started_at,
    me.promo_expires_at,
    -- CTA promosu artık yalnız bireyselde "başlatılabilir" görünür (fiilen
    -- ticari/toptancı için kapalı; bireysel plan kullanmaz).
    coalesce(me.promo_status, 'not_started') = 'not_started'
      and me.promo_started_at is null
      and me.acct is distinct from 'wholesaler'
      and me.acct is distinct from 'commercial',
    public.is_supplier_launch_free_active(auth.uid()),
    case when me.acct = 'wholesaler'
      then public.supplier_launch_free_until() else null end,
    case
      when me.acct = 'commercial' then true
      when me.acct = 'wholesaler' then
        (not public.is_supplier_launch_free_active(auth.uid()))
        and public.app_config_bool('supplier_paid_packages_published', false)
      else false
    end,
    -- Ticari kayıt bazlı ücretsiz ay (diğer hesaplarda false/null).
    public.is_commercial_launch_free_active(auth.uid()),
    case when me.acct = 'commercial'
      then public.commercial_launch_free_start(auth.uid()) else null end,
    case when me.acct = 'commercial'
      then public.commercial_launch_free_until(auth.uid()) else null end,
    case when public.is_commercial_launch_free_active(auth.uid())
      then ceil(extract(epoch from
        (public.commercial_launch_free_until(auth.uid()) - now()))
        / 86400.0)::int
      else 0 end,
    case when me.acct = 'commercial'
      then public.commercial_launch_price_until() else null end,
    -- Bireysel ücretsiz dönem bitişi (yalnız bireyselde dolu; profil yoksa
    -- misafir=bireysel varsayımıyla da dolu). İş hesaplarında null.
    case when me.acct is distinct from 'commercial'
          and me.acct is distinct from 'wholesaler'
      then public.individual_launch_free_until() else null end
  from me;
$function$;

CREATE OR REPLACE FUNCTION public.enqueue_supplier_launch_reminders()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_start timestamptz := public.supplier_launch_free_start();
  v_until timestamptz := public.supplier_launch_free_until();
  v_notice text;
  v_title text;
  v_body text;
  v_date_label text;
  v_count int := 0;
  r record;
begin
  -- Başlangıç VE bitiş tanımlı değilse hatırlatma da etkinleşmez.
  if v_start is null or v_until is null then return 0; end if;
  if now() < v_start or now() >= v_until then return 0; end if;

  if now() >= v_until - interval '7 days' then
    v_notice := 'reminder_7d';
    v_title := 'Tedarikçi ücretsiz dönemi bitmek üzere';
  elsif now() >= v_until - interval '30 days' then
    v_notice := 'reminder_30d';
    v_title := 'Tedarikçi ücretsiz döneminde son 30 gün';
  else
    return 0;
  end if;

  -- Bitiş anı HARİÇ → kullanıcıya son ÜCRETSİZ GÜN gösterilir
  -- (2027-10-01T00:00+03 → "30.09.2027 günü sonuna kadar").
  v_date_label := to_char(
    (v_until at time zone 'Europe/Istanbul') - interval '1 second',
    'DD.MM.YYYY');
  v_body := 'Lansmana özel ücretsiz kullanım ' || v_date_label ||
    ' günü sonunda sona eriyor. Dilerseniz size uygun paketi Paketler ' ||
    'ekranından inceleyip ücretli devam edebilirsiniz. Onayınız olmadan ' ||
    'ücret alınmaz veya abonelik başlatılmaz.';

  for r in
    select p.id
    from public.profiles p
    where p.account_type = 'wholesaler'
      and not exists (
        select 1 from public.user_campaign_notices n
        where n.user_id = p.id
          and n.campaign_key = 'supplier_launch_v1'
          and n.notice_key = v_notice
      )
  loop
    insert into public.user_campaign_notices (user_id, campaign_key, notice_key)
    values (r.id, 'supplier_launch_v1', v_notice)
    on conflict do nothing;
    if found then
      insert into public.notifications
        (recipient_id, actor_id, type, title, body, route)
      values (r.id, null, 'supplier_launch_reminder', v_title, v_body,
              '/plans');
      v_count := v_count + 1;
    end if;
  end loop;

  return v_count;
end;
$function$;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    if exists (select 1 from cron.job
               where jobname = 'supplier-launch-reminders') then
      perform cron.unschedule('supplier-launch-reminders');
    end if;
    perform cron.schedule(
      'supplier-launch-reminders',
      '23 8 * * *',
      'select public.enqueue_supplier_launch_reminders();'
    );
  end if;
end
$$;

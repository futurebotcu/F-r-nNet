-- TASLAK — CANLIYA UYGULANMADI. Asama 5B: lansman/kampanya mekanizmasi.
-- Eski surum etkisi: YOK. Hicbir yayimlanmis surum bu fonksiyonlari dogrudan cagirmaz.
-- KORUNUR (5D'ye kadar): activate_launch_premium_promo (eski surum reposunda var),
--   premium_promo_months anahtari (o fonksiyon okuyor), my_entitlement,
--   ensure_my_entitlement, current_business_plan, effective_supplier_plan.
-- KORUNUR (kalici): app_runtime_config tablosu, listing_max_active_days, academy_*.
-- listing_free_until / listing_payments_enabled 5C'de.

do $$
declare
  v_drop text[] := array['commercial_launch_start','commercial_launch_price_until',
    'commercial_launch_free_start','commercial_launch_free_until','is_commercial_launch_free_active',
    'supplier_launch_free_start','supplier_launch_free_until','is_supplier_launch_free_active',
    'individual_launch_free_until','is_launch_promo_active','enqueue_supplier_launch_reminders'];
  v_bad text;
begin
  select string_agg(distinct p.proname || '->' || t.n, ', ') into v_bad
  from pg_proc p
  join pg_namespace s on s.oid = p.pronamespace
  cross join unnest(v_drop) t(n)
  where s.nspname not in ('pg_catalog', 'information_schema')
    and p.proname <> all (v_drop)
    and p.prosrc ~ ('\m' || t.n || '\M');
  if v_bad is not null then raise exception '5B durdu: govde referansi: %', v_bad; end if;
  select string_agg(x, ', ') into v_bad from (
    select tablename || '.' || policyname x from pg_policies, unnest(v_drop) t(n)
      where coalesce(qual, '') || coalesce(with_check, '') ~ ('\m' || t.n || '\M')
    union all
    select jobname from cron.job, unnest(v_drop) t(n) where command ~ ('\m' || t.n || '\M')
  ) z;
  if v_bad is not null then raise exception '5B durdu: politika/cron referansi: %', v_bad; end if;
end
$$;

-- Bagimlilik sirasi: once cagiranlar.
drop function public.is_commercial_launch_free_active(uuid);
drop function public.commercial_launch_free_until(uuid);
drop function public.commercial_launch_free_start(uuid);
drop function public.commercial_launch_price_until();
drop function public.commercial_launch_start();
drop function public.is_supplier_launch_free_active(uuid);
drop function public.supplier_launch_free_until();
drop function public.supplier_launch_free_start();
drop function public.individual_launch_free_until();
drop function public.is_launch_promo_active(uuid);
drop function public.enqueue_supplier_launch_reminders();

delete from public.app_runtime_config
  where key in ('commercial_launch_start', 'commercial_launch_price_until',
                'individual_launch_free_until', 'supplier_launch_free_start',
                'supplier_launch_free_until', 'supplier_paid_packages_published');

-- TASLAK — CANLIYA UYGULANMADI. Asama 5A: store/webhook altyapisi.
-- Eski surum etkisi: YOK. 1.0.0+1 / 1.0.1+2 / 1.1.0+3 bu nesneleri dogrudan cagirmaz;
-- tek cagiran RevenueCat webhook/sync edge fonksiyonlari zaten silindi (404).
-- CASCADE KULLANILMAZ: beklenmeyen bir bagimli varsa DROP hata verip durur.
-- Geri donus: p5_5a_drop_store_webhook_down.md (yedekten pg_restore -P / -t).

do $$
declare
  v_drop text[] := array['apply_store_subscription','claim_store_payment_event',
    'complete_store_payment_event','mark_listing_fee_paid_from_store','store_product_mapping',
    'store_normalize_product_id','paid_business_plan','store_payment_events',
    'store_subscription_transactions'];
  v_bad text;
begin
  if exists (select 1 from public.store_payment_events)
     or exists (select 1 from public.store_subscription_transactions) then
    raise exception '5A durdu: store tablolarinda satir var (gercek odeme kaydi olabilir)';
  end if;
  -- Silinecek kume DISINDA bir fonksiyon govdesi bunlara referans veriyor mu?
  select string_agg(distinct p.proname || '->' || t.n, ', ') into v_bad
  from pg_proc p
  join pg_namespace s on s.oid = p.pronamespace
  cross join unnest(v_drop) t(n)
  where s.nspname not in ('pg_catalog', 'information_schema')
    and p.proname <> all (v_drop)
    and p.prosrc ~ ('\m' || t.n || '\M');
  if v_bad is not null then raise exception '5A durdu: govde referansi: %', v_bad; end if;
  -- Politika / view / cron referansi?
  select string_agg(x, ', ') into v_bad from (
    select tablename || '.' || policyname x from pg_policies, unnest(v_drop) t(n)
      where coalesce(qual, '') || coalesce(with_check, '') ~ ('\m' || t.n || '\M')
    union all
    select viewname from pg_views, unnest(v_drop) t(n) where definition ~ ('\m' || t.n || '\M')
    union all
    select jobname from cron.job, unnest(v_drop) t(n) where command ~ ('\m' || t.n || '\M')
  ) z;
  if v_bad is not null then raise exception '5A durdu: politika/view/cron referansi: %', v_bad; end if;
end
$$;

drop function public.apply_store_subscription(uuid, text, text, text, text, text, text,
  timestamptz, bigint, uuid, jsonb);
drop function public.claim_store_payment_event(text, text, uuid, text, text, text, text,
  text, text, bigint, jsonb, boolean);
drop function public.complete_store_payment_event(text, text, text);
drop function public.mark_listing_fee_paid_from_store(uuid, text, uuid);
drop function public.store_product_mapping(text);
drop function public.store_normalize_product_id(text);
drop function public.paid_business_plan(uuid);
drop table public.store_payment_events;
drop table public.store_subscription_transactions;

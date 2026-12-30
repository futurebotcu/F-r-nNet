-- TASLAK — CANLIYA UYGULANMADI. Asama 5C: ilan ucreti mantigini kaldir, ilan suresi
-- yonetimini ayri trigger'a tasi.
--
-- Bugun trg_normalize_listing_fee iki isi birlikte yapiyor:
--   (1) INSERT'te expires_at = now() + listing_max_active_days (istemci degeri yok sayilir),
--       UPDATE'te expires_at korunur;
--   (2) fee_* kolonlarini sunucu belirler (istemci fee_* yazamaz).
-- Yeni normalize_listing_expiry (1)'i AYNEN yapar; (2)'yi sabit "ucretsiz" olarak 5D'ye
-- kadar surdurur, cunku fee_* kolonlari 5D'ye kadar durur ve eski surumler fee_status okur.
--
-- Yonetici bayragi: 'app.listing_fee_admin' AYNI isimle korunur. republish_listing (yeniden
-- yayinda sureyi uzatir) ve expire_old_listings (cron, suresi dolani kapatir) bu bayragi
-- transaction-local acar; trigger bayrak aciksa satira dokunmaz. Bu fonksiyonlara dokunulmaz.
--
-- Eski surum etkisi: YOK. create_listing_payment_intent yalniz 'pending' ilanin odeme
-- butonundan cagrilir; pending ilan 0 ve yeni ilan pending olamaz (guard asagida).
-- Siralama: BEFORE trigger'lar isim sirasiyla calisir. trg_normalize_listing_expiry,
-- eskisi gibi snapshot_author ve updated_at'ten SONRA calisir.

do $$
begin
  if exists (select 1 from public.job_offer_posts where fee_status = 'pending')
     or exists (select 1 from public.market_listings where fee_status = 'pending') then
    raise exception '5C durdu: pending (odeme bekleyen) ilan var';
  end if;
  if exists (select 1 from public.listing_payment_intents) then
    raise exception '5C durdu: listing_payment_intents bos degil';
  end if;
end
$$;

create or replace function public.normalize_listing_expiry()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_days int;
begin
  -- republish_listing / expire_old_listings: sureyi bilerek degistirir.
  if current_setting('app.listing_fee_admin', true) = 'on' then
    return new;
  end if;

  if tg_op = 'INSERT' then
    v_days := public.app_config_int('listing_max_active_days', 30);
    -- Istemci expires_at degeri guvenilmez; yeni ilanin suresini sunucu belirler.
    new.expires_at := now() + make_interval(days => v_days);
    -- 5D'ye kadar: ucret kolonlari sabit ucretsiz (istemci yazamaz).
    new.fee_required := false;
    new.fee_amount_cents := 0;
    new.fee_currency := 'TRY';
    new.fee_status := 'waived';
    new.paid_at := null;
    new.payment_reference := null;
    return new;
  end if;

  -- UPDATE: duzenleme mevcut sureyi sifirlamaz / uzatmaz.
  new.expires_at := old.expires_at;
  new.fee_required := old.fee_required;
  new.fee_amount_cents := old.fee_amount_cents;
  new.fee_currency := old.fee_currency;
  new.fee_status := old.fee_status;
  new.paid_at := old.paid_at;
  new.payment_reference := old.payment_reference;
  return new;
end;
$$;

-- Trigger fonksiyonu dogrudan cagrilamaz (normalize_listing_fee ile ayni hijyen).
revoke all on function public.normalize_listing_expiry() from public, anon, authenticated;

-- Ayni transaction'da: yeni trigger once eklenir, eski sonra kaldirilir -> sure korumasiz an yok.
create trigger trg_normalize_listing_expiry
  before insert or update on public.job_offer_posts
  for each row execute function public.normalize_listing_expiry();
create trigger trg_normalize_listing_expiry
  before insert or update on public.market_listings
  for each row execute function public.normalize_listing_expiry();

drop trigger trg_normalize_listing_fee on public.job_offer_posts;
drop trigger trg_normalize_listing_fee on public.market_listings;
drop function public.normalize_listing_fee();

drop function public.can_publish_listing_without_payment(uuid, text);
drop function public.my_listing_fee(text);
drop function public.is_listing_fee_required(uuid, text);
drop function public.get_listing_fee_amount_cents(uuid, text);
drop function public.create_listing_payment_intent(text, uuid);
drop function public.mark_listing_fee_paid(uuid, text);
drop function public.is_listing_payment_enabled();
drop table public.listing_payment_intents;

delete from public.app_runtime_config
  where key in ('listing_free_until', 'listing_payments_enabled');

-- Son kontrol: her iki tabloda tam olarak bir sure trigger'i ve eski trigger yok.
do $$
begin
  if (select count(*) from pg_trigger
      where tgname = 'trg_normalize_listing_expiry'
        and tgrelid in ('public.job_offer_posts'::regclass, 'public.market_listings'::regclass)) <> 2 then
    raise exception '5C: sure trigger''i eksik';
  end if;
  if exists (select 1 from pg_trigger where tgname = 'trg_normalize_listing_fee') then
    raise exception '5C: eski trigger hala duruyor';
  end if;
  if not exists (select 1 from public.app_runtime_config where key = 'listing_max_active_days') then
    raise exception '5C: listing_max_active_days anahtari kayboldu';
  end if;
end
$$;

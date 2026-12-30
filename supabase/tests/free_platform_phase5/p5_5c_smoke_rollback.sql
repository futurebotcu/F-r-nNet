-- Asama 5C — GERI ALINAN duman testi (Asama 1 smoke kalibi).
-- Tek islem; sonunda kasitli RAISE EXCEPTION ile biter, hicbir sey kalici yazilmaz.
-- Kullanim: p5_5c_listing_expiry_swap.sql'in ARDINA eklenip AYNI islemde calistirilir
-- (kuru calistirma). Sonuclar 'SMOKE_RESULTS' basligiyla hata mesajinda doner.
-- Beklenen: tum satirlar 'OK'. Herhangi bir 'FAIL' -> migration uygulanmaz.
do $smoke$
declare
  r text[] := '{}';
  u uuid;   -- ilan sahibi
  v uuid;   -- baska kullanici
  v_job uuid;
  v_mkt uuid;
  v_exp timestamptz;
  v_exp2 timestamptz;
  v_st text;
  v_amt int;
  v_act boolean;
  v_n int;
  v_days int := public.app_config_int('listing_max_active_days', 30);
begin
  select id into u from public.profiles where account_type = 'commercial' order by id limit 1;
  select id into v from public.profiles where id <> u order by id limit 1;

  -- ── Sahip olarak ilan ekleme: istemci sure/ucret degerleri yok sayilmali ──
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
  insert into public.job_offer_posts (owner_id, title, role_title, expires_at, fee_status, fee_amount_cents, fee_required)
    values (u, 'SMOKE is ilani', 'Usta', now() + interval '365 days', 'pending', 5000, true)
    returning id, expires_at, fee_status, fee_amount_cents into v_job, v_exp, v_st, v_amt;
  insert into public.market_listings (owner_id, title, category, expires_at, fee_status)
    values (u, 'SMOKE ekipman', 'diger', now() + interval '365 days', 'pending')
    returning id into v_mkt;
  execute 'reset role';

  r := r || (case when abs(extract(epoch from (v_exp - (now() + make_interval(days => v_days))))) < 60
    then 'C01 yeni is ilani suresi = ' || v_days || ' gun: OK' else 'C01 FAIL expires_at=' || v_exp end);
  r := r || (case when v_st = 'waived' and v_amt = 0
    then 'C02 istemci fee_status=pending/5000 yok sayildi: OK' else 'C02 FAIL ' || v_st || '/' || v_amt end);
  select expires_at, fee_status into v_exp2, v_st from public.market_listings where id = v_mkt;
  r := r || (case when abs(extract(epoch from (v_exp2 - (now() + make_interval(days => v_days))))) < 60 and v_st = 'waived'
    then 'C03 yeni pazar ilani suresi + ucretsiz: OK' else 'C03 FAIL ' || v_exp2 || ' ' || v_st end);

  -- ── Sahip olarak duzenleme: sure sifirlanmamali / uzatilmamali ──
  execute 'set local role authenticated';
  update public.job_offer_posts
    set title = 'SMOKE duzenlendi', expires_at = now() + interval '999 days', fee_status = 'pending'
    where id = v_job;
  update public.market_listings set title = 'SMOKE duzenlendi', expires_at = null where id = v_mkt;
  execute 'reset role';
  select expires_at, fee_status into v_exp2, v_st from public.job_offer_posts where id = v_job;
  r := r || (case when v_exp2 = v_exp and v_st = 'waived'
    then 'C04 duzenleme sureyi/ucreti degistirmedi: OK' else 'C04 FAIL ' || v_exp2 || ' ' || v_st end);
  select expires_at into v_exp2 from public.market_listings where id = v_mkt;
  r := r || (case when v_exp2 is not null
    then 'C05 pazar ilani expires_at=null yazilamadi: OK' else 'C05 FAIL sure silindi' end);
  select title into v_st from public.job_offer_posts where id = v_job;
  r := r || (case when v_st = 'SMOKE duzenlendi' then 'C06 normal alan guncellemesi calisti: OK' else 'C06 FAIL' end);

  -- ── Baska kullanici: sahiplik RLS ──
  perform set_config('request.jwt.claims', json_build_object('sub', v, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
  update public.job_offer_posts set title = 'SMOKE yabanci' where id = v_job;
  get diagnostics v_n = row_count;
  execute 'reset role';
  r := r || (case when v_n = 0 then 'C07 baska kullanici guncelleyemedi: OK' else 'C07 FAIL ' || v_n || ' satir' end);

  -- ── Suresi dolma: cron fonksiyonu (zamani yonetici bayragiyla geri al) ──
  perform set_config('app.listing_fee_admin', 'on', true);
  update public.job_offer_posts set expires_at = now() - interval '1 minute' where id = v_job;
  update public.market_listings set expires_at = now() - interval '1 minute' where id = v_mkt;
  perform set_config('app.listing_fee_admin', 'off', true);
  perform public.expire_old_listings();
  select is_active into v_act from public.job_offer_posts where id = v_job;
  select status into v_st from public.market_listings where id = v_mkt;
  r := r || (case when v_act = false and v_st = 'expired'
    then 'C08 expire_old_listings suresi dolani kapatti: OK' else 'C08 FAIL ' || v_act || ' ' || v_st end);

  -- Suresi dolmus ilan baskasina gorunmemeli
  perform set_config('request.jwt.claims', json_build_object('sub', v, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
  select count(*) into v_n from public.job_offer_posts where id = v_job;
  execute 'reset role';
  r := r || (case when v_n = 0 then 'C09 suresi dolan ilan baskasina gizli: OK' else 'C09 FAIL gorunuyor' end);

  -- ── Yeniden yayin: sahip, sure yeniden 30 gun ──
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
  perform public.republish_listing('job_offer', v_job);
  perform public.republish_listing('market', v_mkt);
  execute 'reset role';
  select is_active, expires_at into v_act, v_exp2 from public.job_offer_posts where id = v_job;
  r := r || (case when v_act and abs(extract(epoch from (v_exp2 - (now() + make_interval(days => v_days))))) < 60
    then 'C10 republish_listing sureyi yeniledi: OK' else 'C10 FAIL ' || v_act || ' ' || v_exp2 end);
  select status into v_st from public.market_listings where id = v_mkt;
  r := r || (case when v_st = 'active' then 'C11 pazar ilani yeniden yayinda: OK' else 'C11 FAIL ' || v_st end);

  -- Baska kullanici republish edemez
  perform set_config('request.jwt.claims', json_build_object('sub', v, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
  select public.republish_listing('job_offer', v_job)::int into v_n;
  execute 'reset role';
  r := r || (case when v_n = 0 then 'C12 baska kullanici republish edemedi: OK' else 'C12 FAIL' end);

  -- Bayrak transaction disina sizmamali
  r := r || (case when coalesce(current_setting('app.listing_fee_admin', true), '') <> 'on'
    then 'C13 yonetici bayragi kapali: OK' else 'C13 FAIL bayrak acik kaldi' end);

  -- ── Korunan nesneler ──
  select count(*) into v_n from cron.job where jobname in ('expire-old-listings', 'academy-worker-tick');
  r := r || (case when v_n = 2 then 'C14 korunan cronlar 2/2: OK' else 'C14 FAIL ' || v_n end);
  select count(*) into v_n from pg_proc where pronamespace = 'public'::regnamespace
    and proname in ('my_entitlement', 'ensure_my_entitlement', 'current_business_plan',
                    'effective_supplier_plan', 'b2b_request_accepts_reply', 'has_business_feature');
  r := r || (case when v_n = 6 then 'C15 eski surum RPC + guvenlik fonksiyonlari 6/6: OK' else 'C15 FAIL ' || v_n end);
  -- normalize_listing_expiry dogrudan cagrilamaz
  r := r || (case when not has_function_privilege('authenticated', 'public.normalize_listing_expiry()', 'execute')
    then 'C16 trigger fonksiyonu istemciye kapali: OK' else 'C16 FAIL' end);

  raise exception 'SMOKE_RESULTS%', E'\n' || array_to_string(r, E'\n');
end
$smoke$;

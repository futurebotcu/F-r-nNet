-- Ücretsiz Platform Aşama 1 — canlı veritabanında GERİ ALINAN duman testi.
--
-- Tek işlem içinde çalışır ve sonunda kasıtlı RAISE EXCEPTION ile biter:
-- eklenen tüm test satırları, config simülasyonları, bildirimler ve pg_net
-- push kuyruğu kayıtları GERİ ALINIR (kalıcı hiçbir şey yazılmaz).
-- Sonuçlar hata mesajında 'SMOKE_RESULTS' başlığıyla döner.
--
-- Kullanım: (a) tek başına → mevcut durum; (b) migration SQL'inin ardına
-- eklenerek → migration'ın kuru çalıştırması (dry-run).
do $smoke$
declare
  r text[] := '{}';
  c uuid := '0f398485-d159-4cbb-bc1a-9806cf778121';  -- ücretsiz ayı bitmiş ticari
  c2 uuid;
  s uuid := 'f99768f9-04d1-4be0-a2f0-f90dc37549c0';  -- mağazalı tedarikçi
  s2 uuid;
  i1 uuid;
  i2 uuid;
  v_shop uuid;
  v_dealer uuid;
  v_req uuid;
  v_job uuid;
  v_mkt uuid;
  v_exp timestamptz;
  v_exp2 timestamptz;
  v_n int;
  v_t text;
  k int;
  ent record;
begin
  select id into c2 from public.profiles
    where account_type = 'commercial' and id <> c order by id limit 1;
  select id into s2 from public.profiles
    where account_type = 'wholesaler' and id <> s order by id limit 1;
  select id into i1 from public.profiles
    where account_type = 'individual' order by id limit 1;
  select id into i2 from public.profiles
    where account_type = 'individual' order by id offset 1 limit 1;
  select id into v_shop from public.b2b_supplier_shops
    where owner_id = s order by created_at limit 1;

  -- Tedarikçi lansman kampanyası BİTMİŞ gibi simüle edilir: limitlerin
  -- kampanyadan bağımsız kalktığı kanıtlanır (geri alınır).
  update public.app_runtime_config
    set value = to_jsonb((now() - interval '1 day')::text)
    where key = 'supplier_launch_free_until';

  -- ── TİCARİ (ücretsiz ayı bitmiş hesap) ─────────────────────────────
  perform set_config('request.jwt.claims',
    json_build_object('sub', c, 'role', 'authenticated')::text, true);

  begin
    execute 'set local role authenticated';
    insert into public.branches (owner_id, name) values (c, 'SMOKE sube');
    execute 'reset role';
    r := r || 'T01 ticari sube ekleme: OK'::text;
  exception when others then
    r := r || ('T01 ticari sube ekleme: RED ' || sqlerrm);
  end;

  begin
    execute 'set local role authenticated';
    insert into public.dealers (owner_id, name) values (c, 'SMOKE bayi')
      returning id into v_dealer;
    execute 'reset role';
    r := r || 'T02 ticari bayi ekleme: OK'::text;
  exception when others then
    r := r || ('T02 ticari bayi ekleme: RED ' || sqlerrm);
  end;

  -- Bayi tahsilat/teslimat (gerçek ticari işlev). Bayi eklenemediyse
  -- (baseline) mevcut bir bayi üzerinde değil, atlanır.
  if v_dealer is not null then
    begin
      execute 'set local role authenticated';
      insert into public.dealer_transactions (owner_id, dealer_id, type, amount)
        values (c, v_dealer, 'delivery', 250);
      insert into public.dealer_transactions
        (owner_id, dealer_id, type, amount, payment_method)
        values (c, v_dealer, 'payment', 100, 'cash');
      execute 'reset role';
      r := r || 'T03 bayi teslimat + tahsilat: OK'::text;
    exception when others then
      r := r || ('T03 bayi teslimat + tahsilat: RED ' || sqlerrm);
    end;
  else
    r := r || 'T03 bayi teslimat + tahsilat: ATLANDI (bayi yok)'::text;
  end if;

  begin
    execute 'set local role authenticated';
    insert into public.dealer_drivers (owner_id, driver_user_id, name)
      values (c, i1, 'SMOKE sofor');
    execute 'reset role';
    r := r || 'T04 ticari sofor ekleme: OK'::text;
  exception when others then
    r := r || ('T04 ticari sofor ekleme: RED ' || sqlerrm);
  end;

  begin
    execute 'set local role authenticated';
    insert into public.debt_expense_entries (owner_id, kind)
      values (c, 'expense');
    execute 'reset role';
    r := r || 'T05 ticari borc-gider ekleme: OK'::text;
  exception when others then
    r := r || ('T05 ticari borc-gider ekleme: RED ' || sqlerrm);
  end;

  v_n := 0;
  begin
    execute 'set local role authenticated';
    for k in 1..7 loop
      insert into public.recipe_calculations
        (owner_id, flour_kg, water_percent, yeast_percent, salt_percent,
         unit_weight_gr)
        values (c, 10, 60, 2, 2, 250);
      v_n := k;
    end loop;
    execute 'reset role';
    r := r || ('T06 ticari 7 recete (sinir 5 idi): OK ' || v_n || '/7');
  exception when others then
    r := r || ('T06 ticari 7 recete: RED ' || v_n || '/7 sonra ' || sqlerrm);
  end;

  begin
    execute 'set local role authenticated';
    select * into ent from public.my_entitlement();
    execute 'reset role';
    r := r || ('T07 ticari my_entitlement: eff=' || ent.effective_plan
      || ' recipe_limit=' || ent.recipe_limit
      || ' dealer_limit=' || ent.dealer_limit
      || ' branches=' || ent.can_use_branches
      || ' purchase_allowed=' || ent.subscription_purchase_allowed
      || ' free_period_ends=' || coalesce(ent.free_period_ends_at::text, 'null')
      || ' launch_price_until=' || coalesce(ent.launch_price_until::text, 'null'));
  exception when others then
    r := r || ('T07 ticari my_entitlement: HATA ' || sqlerrm);
  end;

  -- Erişim izolasyonu: başka kullanıcı adına bayi ekleme.
  begin
    execute 'set local role authenticated';
    insert into public.dealers (owner_id, name) values (c2, 'SMOKE yabanci');
    execute 'reset role';
    r := r || 'T08 baskasi adina bayi ekleme: ACIK (BEKLENMEYEN)'::text;
  exception when others then
    r := r || ('T08 baskasi adina bayi ekleme: RED (beklenen) ' || sqlerrm);
  end;

  -- ── TEDARİKÇİ (kampanya bitmiş simülasyonu) ───────────────────────
  perform set_config('request.jwt.claims',
    json_build_object('sub', s, 'role', 'authenticated')::text, true);

  v_n := 0;
  begin
    execute 'set local role authenticated';
    for k in 1..3 loop
      insert into public.b2b_products (shop_id, name)
        values (v_shop, 'SMOKE urun ' || k);
      v_n := k;
    end loop;
    execute 'reset role';
    r := r || ('T09 tedarikci 3 urun (free sinir 1): OK ' || v_n || '/3');
  exception when others then
    r := r || ('T09 tedarikci 3 urun: RED ' || v_n || '/3 sonra ' || sqlerrm);
  end;

  v_n := 0;
  begin
    execute 'set local role authenticated';
    for k in 1..2 loop
      insert into public.b2b_campaigns (shop_id, title, published)
        values (v_shop, 'SMOKE kampanya ' || k, true);
      v_n := k;
    end loop;
    execute 'reset role';
    r := r || ('T10 tedarikci 2 kampanya (free sinir 0): OK ' || v_n || '/2');
  exception when others then
    r := r || ('T10 tedarikci 2 kampanya: RED ' || v_n || '/2 sonra ' || sqlerrm);
  end;

  begin
    execute 'set local role authenticated';
    select * into ent from public.my_entitlement();
    execute 'reset role';
    r := r || ('T11 tedarikci my_entitlement: sup_plan='
      || ent.supplier_effective_plan
      || ' urun=' || ent.supplier_product_limit
      || ' kampanya=' || ent.supplier_campaign_limit
      || ' cevap=' || ent.supplier_monthly_reply_limit
      || ' launch_active=' || ent.supplier_launch_free_active
      || ' purchase_allowed=' || ent.subscription_purchase_allowed);
  exception when others then
    r := r || ('T11 tedarikci my_entitlement: HATA ' || sqlerrm);
  end;

  -- Başka tedarikçinin mağazasına ürün ekleme (mağaza sahipliği korunmalı).
  if s2 is not null then
    perform set_config('request.jwt.claims',
      json_build_object('sub', s2, 'role', 'authenticated')::text, true);
    begin
      execute 'set local role authenticated';
      insert into public.b2b_products (shop_id, name)
        values (v_shop, 'SMOKE yabanci urun');
      execute 'reset role';
      r := r || 'T12 baska magazaya urun: ACIK (BEKLENMEYEN)'::text;
    exception when others then
      r := r || ('T12 baska magazaya urun: RED (beklenen) ' || sqlerrm);
    end;
  end if;

  -- Teklif cevabı: ticari alıcı 4 açık talep açar, tedarikçi 4'üne cevap
  -- verir (free aylık sınır 3 idi).
  v_n := 0;
  for k in 1..4 loop
    perform set_config('request.jwt.claims',
      json_build_object('sub', c, 'role', 'authenticated')::text, true);
    begin
      execute 'set local role authenticated';
      insert into public.b2b_quote_requests (buyer_id, target_type, note)
        values (c, 'shop', 'SMOKE talep ' || k)
        returning id into v_req;
      execute 'reset role';
    exception when others then
      r := r || ('T13 alici talep ' || k || ': RED ' || sqlerrm);
      v_req := null;
    end;
    if v_req is not null then
      perform set_config('request.jwt.claims',
        json_build_object('sub', s, 'role', 'authenticated')::text, true);
      begin
        execute 'set local role authenticated';
        insert into public.b2b_quote_replies (quote_request_id, supplier_shop_id)
          values (v_req, v_shop);
        execute 'reset role';
        v_n := v_n + 1;
      exception when others then
        r := r || ('T13 cevap ' || k || ': RED ' || sqlerrm);
      end;
    end if;
  end loop;
  r := r || ('T13 tedarikci 4 teklif cevabi (free sinir 3/ay): ' || v_n || '/4');

  -- B2B güvenlik: kapalı talebe cevap reddedilmeli.
  perform set_config('request.jwt.claims',
    json_build_object('sub', c, 'role', 'authenticated')::text, true);
  v_req := null;
  begin
    execute 'set local role authenticated';
    insert into public.b2b_quote_requests (buyer_id, target_type, note)
      values (c, 'shop', 'SMOKE kapali talep')
      returning id into v_req;
    execute 'reset role';
  exception when others then
    r := r || ('T14 kapali talep olusturma: RED ' || sqlerrm);
  end;
  if v_req is not null then
    update public.b2b_quote_requests set status = 'closed' where id = v_req;
    perform set_config('request.jwt.claims',
      json_build_object('sub', s, 'role', 'authenticated')::text, true);
    begin
      execute 'set local role authenticated';
      insert into public.b2b_quote_replies (quote_request_id, supplier_shop_id)
        values (v_req, v_shop);
      execute 'reset role';
      r := r || 'T14 kapali talebe cevap: ACIK (BEKLENMEYEN)'::text;
    exception when others then
      r := r || ('T14 kapali talebe cevap: RED (beklenen) ' || sqlerrm);
    end;
  end if;

  -- ── İLANLAR ──────────────────────────────────────────────────────
  perform set_config('request.jwt.claims',
    json_build_object('sub', i1, 'role', 'authenticated')::text, true);
  begin
    execute 'set local role authenticated';
    insert into public.job_offer_posts (owner_id, title, role_title)
      values (i1, 'SMOKE is ilani', 'Usta')
      returning id, expires_at into v_job, v_exp;
    insert into public.market_listings (owner_id, title, category)
      values (i1, 'SMOKE ekipman', 'ekipman')
      returning id into v_mkt;
    execute 'reset role';
    select fee_status || '/' || fee_amount_cents || '/' || fee_required
      into v_t from public.job_offer_posts where id = v_job;
    r := r || ('T15 is ilani ucret (status/kurus/zorunlu): ' || v_t
      || ' sure_gun=' || round(extract(epoch from (v_exp - now())) / 86400));
    select fee_status || '/' || fee_amount_cents || '/' || fee_required
      into v_t from public.market_listings where id = v_mkt;
    r := r || ('T15 ekipman ilani ucret (status/kurus/zorunlu): ' || v_t);
  exception when others then
    r := r || ('T15 ilan olusturma: RED ' || sqlerrm);
  end;

  if v_job is not null then
    -- Başka kullanıcı yeni ilanları hemen görmeli.
    perform set_config('request.jwt.claims',
      json_build_object('sub', i2, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    select count(*) into v_n from public.job_offer_posts where id = v_job;
    select v_n * 10 + count(*) into v_n from public.market_listings where id = v_mkt;
    execute 'reset role';
    r := r || ('T16 yeni ilanlar baskasina gorunur (is,ekipman): '
      || (v_n / 10) || ',' || (v_n % 10));

    -- Ödeme bekleyen (pending) ilan görünür olmalı.
    perform set_config('app.listing_fee_admin', 'on', true);
    update public.job_offer_posts set fee_status = 'pending' where id = v_job;
    perform set_config('app.listing_fee_admin', 'off', true);
    execute 'set local role authenticated';
    select count(*) into v_n from public.job_offer_posts where id = v_job;
    execute 'reset role';
    r := r || ('T17 pending ilan baskasina gorunur: ' || v_n);

    -- Ödeme niyeti (50 TL) açılamamalı.
    perform set_config('request.jwt.claims',
      json_build_object('sub', i1, 'role', 'authenticated')::text, true);
    begin
      execute 'set local role authenticated';
      perform public.create_listing_payment_intent('job_offer', v_job);
      execute 'reset role';
      r := r || 'T18 ilan odeme niyeti: ACILDI (BEKLENMEYEN)'::text;
    exception when others then
      r := r || ('T18 ilan odeme niyeti: RED (beklenen) ' || sqlerrm);
    end;

    -- Sahibi expires_at'i uzatamaz (30 gün yaşam döngüsü korunur).
    execute 'set local role authenticated';
    update public.job_offer_posts set expires_at = now() + interval '365 days'
      where id = v_job;
    execute 'reset role';
    select expires_at into v_exp2 from public.job_offer_posts where id = v_job;
    r := r || ('T19 sahibi sureyi uzatamaz: '
      || case when v_exp2 = v_exp then 'KORUNDU' else 'DEGISTI' end);

    -- Süresi dolmuş ilan başkasına görünmemeli.
    perform set_config('app.listing_fee_admin', 'on', true);
    update public.market_listings set expires_at = now() - interval '1 hour'
      where id = v_mkt;
    perform set_config('app.listing_fee_admin', 'off', true);
    perform set_config('request.jwt.claims',
      json_build_object('sub', i2, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    select count(*) into v_n from public.market_listings where id = v_mkt;
    execute 'reset role';
    r := r || ('T20 suresi dolmus ilan baskasina gorunur: ' || v_n);
  end if;

  -- Başka kullanıcının işletme verisi okunamaz.
  perform set_config('request.jwt.claims',
    json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
  select count(*) into v_n from public.dealers where owner_id = c;
  select v_n * 100 + count(*) into v_n from public.debt_expense_entries
    where owner_id = c;
  select v_n * 100 + count(*) into v_n from public.recipe_calculations
    where owner_id = c and true;
  execute 'reset role';
  r := r || ('T21 baska ticari, c verisini goruyor (bayi*10000+borc*100+recete): '
    || v_n);

  -- ── CRON / HATIRLATMA ───────────────────────────────────────────
  select count(*) into v_n from cron.job
    where jobname = 'supplier-launch-reminders';
  r := r || ('T22 supplier-launch-reminders cron sayisi: ' || v_n);
  select count(*) into v_n from cron.job
    where jobname in ('expire-old-listings', 'academy-worker-tick');
  r := r || ('T23 korunan cronlar (expire+academy): ' || v_n || '/2');

  -- Hatırlatma penceresi içindeymiş gibi simüle (bitişe 5 gün).
  update public.app_runtime_config
    set value = to_jsonb((now() + interval '5 days')::text)
    where key = 'supplier_launch_free_until';
  select public.enqueue_supplier_launch_reminders() into v_n;
  r := r || ('T24 hatirlatma fonksiyonu (pencere icinde) uretilen: ' || v_n);

  raise exception 'SMOKE_RESULTS%', E'\n' || array_to_string(r, E'\n');
end
$smoke$;

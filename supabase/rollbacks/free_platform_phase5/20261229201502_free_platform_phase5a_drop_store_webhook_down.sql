-- FirinNet Asama 5A ROLLBACK. URETILDI (elle duzenleme): p5_render_rollback.ps1
-- Kaynak yedek: C:\Users\trult\FirinNetBackups\firinnet_20261228_143547\db.dump
-- db.dump SHA256: F2B5CC589EF1B5578FD278B7C7A243C0FBADD81993C9292DEA42DFA7399B8342
-- Calistirma: firinnet_phase5_rollback.ps1 -Stage 5A  (psql -X -1 -v ON_ERROR_STOP=1 -f; TEK ISLEM)
-- Geri yuklenen: 7 fonksiyon, 2 tablo, 0 ayar; nesne kaydi 21, ACL kaydi 9

-- (0) Durum korumasi
do $p5guard$
begin
  if to_regprocedure('public.is_launch_promo_active(uuid)') is null then
    raise exception '5A rollback durdu: once 5B geri alinmali (is_launch_promo_active yok)';
  end if;
  if to_regclass('public.store_payment_events') is not null or to_regclass('public.store_subscription_transactions') is not null then
    raise exception '5A rollback durdu: store tablolari zaten var (5A uygulanmamis ya da geri alinmis)';
  end if;end
$p5guard$;

-- (1) Yedekten nesneler (ACL kayitlari haric) ------------------------------
--
-- PostgreSQL database dump
--

\restrict nEjsYzK3BPj0A2BQWAXdAWx0XNIViVoaNnRDHzbVqglcUzaEvJbaRLXXy5LuseS

-- Dumped from database version 17.6
-- Dumped by pg_dump version 18.1

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: apply_store_subscription(uuid, text, text, text, text, text, text, timestamp with time zone, bigint, uuid, jsonb); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.apply_store_subscription(p_user_id uuid, p_product_id text, p_status text, p_store text DEFAULT NULL::text, p_environment text DEFAULT NULL::text, p_transaction_id text DEFAULT NULL::text, p_original_transaction_id text DEFAULT NULL::text, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_event_timestamp_ms bigint DEFAULT NULL::bigint, p_event_id uuid DEFAULT NULL::uuid, p_raw jsonb DEFAULT NULL::jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_product_id text := public.store_normalize_product_id(p_product_id);
  v_acct text;
  v_plan text;
  v_kind text;
  v_user_acct text;
  v_effective_acct text;
  v_active boolean;
  v_existing_status text;
  v_existing_expires_at timestamptz;
  v_existing_transaction_id text;
  v_existing_event_timestamp_ms bigint;
  v_has_open_period boolean;
  v_period_ends_at timestamptz;
begin
  select account_type, plan, kind into v_acct, v_plan, v_kind
  from public.store_product_mapping(v_product_id);
  if v_kind is distinct from 'subscription' then
    return 'ignored_not_subscription';
  end if;

  select account_type into v_user_acct from public.profiles where id = p_user_id;
  if v_user_acct not in ('commercial', 'wholesaler') then
    return 'ignored_not_business_account';
  end if;
  if v_acct is not null and v_user_acct is distinct from v_acct then
    return 'ignored_wrong_account_type';
  end if;
  v_effective_acct := coalesce(v_acct, v_user_acct);
  v_active := (p_status = 'active');

  select status, expires_at, transaction_id, last_event_timestamp_ms
    into
      v_existing_status,
      v_existing_expires_at,
      v_existing_transaction_id,
      v_existing_event_timestamp_ms
  from public.store_subscription_transactions
  where user_id = p_user_id and product_id = v_product_id;

  -- RevenueCat webhook events can arrive more than once or out of order.
  -- Official event_timestamp_ms plus transaction id prevents old active events
  -- from reopening refunded periods while allowing a newer transaction to open.
  if p_event_timestamp_ms is not null
     and v_existing_event_timestamp_ms is not null
     and p_event_timestamp_ms < v_existing_event_timestamp_ms then
    return 'ignored_stale_subscription_event';
  end if;

  if v_existing_status = 'refunded'
     and p_status = 'active'
     and p_transaction_id is not null
     and p_transaction_id = v_existing_transaction_id then
    return 'ignored_refunded_transaction';
  end if;

  -- REST snapshot (sync) çağrıları transaction id taşımayabilir. Refund
  -- sonrası, yeni dönemi KANITLAMAYAN (tx id'siz ve süresi refund edilen
  -- döneme eşit/daha kısa) bir active snapshot aynı dönemi yeniden açamaz.
  -- Gerçek yeni satın alma daha ileri bir expires_at ile gelir ve geçer.
  if v_existing_status = 'refunded'
     and p_status = 'active'
     and p_transaction_id is null
     and (p_expires_at is null
          or (v_existing_expires_at is not null
              and p_expires_at <= v_existing_expires_at)) then
    return 'ignored_refunded_transaction';
  end if;

  -- Also protect against an old expiration/refund for a previous period closing
  -- a newer active period if provider timestamps are unavailable. Yalnız
  -- timestamp'siz (REST snapshot) çağrılar için: resmi event_timestamp_ms
  -- varsa sıralamayı yukarıdaki guard belirler — daha YENİ bir REFUND/
  -- EXPIRATION olayı dönemi meşru şekilde kısaltabilmelidir.
  if (p_event_timestamp_ms is null or v_existing_event_timestamp_ms is null)
     and v_existing_status = 'active'
     and v_existing_expires_at is not null
     and p_expires_at is not null
     and v_existing_expires_at > p_expires_at
     and v_existing_expires_at > now() then
    return 'ignored_stale_subscription_event';
  end if;

  insert into public.store_subscription_transactions
    (user_id, account_type, plan, product_id, store, environment,
     transaction_id, original_transaction_id, status, purchased_at,
     expires_at, cancelled_at, last_event_id, last_event_timestamp_ms,
     raw_payload)
  values (p_user_id, v_effective_acct, v_plan, v_product_id, p_store,
     p_environment, p_transaction_id, p_original_transaction_id, p_status,
     case when v_active then now() else null end, p_expires_at,
     case when v_active then null else now() end, p_event_id,
     p_event_timestamp_ms, p_raw)
  on conflict (user_id, product_id) do update set
    status = excluded.status,
    plan = excluded.plan,
    expires_at = excluded.expires_at,
    transaction_id = coalesce(excluded.transaction_id,
      store_subscription_transactions.transaction_id),
    cancelled_at = case when excluded.status = 'active' then null else now() end,
    last_event_id = excluded.last_event_id,
    last_event_timestamp_ms = coalesce(excluded.last_event_timestamp_ms,
      store_subscription_transactions.last_event_timestamp_ms),
    raw_payload = coalesce(excluded.raw_payload,
      store_subscription_transactions.raw_payload),
    updated_at = now();

  if v_active then
    -- Aylık↔yıllık geçişte (PRODUCT_CHANGE vb.) eski ürünün active olayı
    -- entitlement dönemini KISALTAMAZ: dönem sonu, kullanıcının tüm geçerli
    -- aboneliklerinin en geniş expires_at değeridir.
    select
      bool_or(s.expires_at is null),
      max(s.expires_at)
    into v_has_open_period, v_period_ends_at
    from public.store_subscription_transactions s
    where s.user_id = p_user_id
      and s.status = 'active'
      and (s.expires_at is null or s.expires_at > now());
    if coalesce(v_has_open_period, false) then
      v_period_ends_at := null;
    else
      v_period_ends_at := coalesce(v_period_ends_at, p_expires_at);
    end if;

    update public.user_entitlements set
      plan = v_plan, source = 'iap',
      current_period_started_at = now(),
      current_period_ends_at = v_period_ends_at,
      updated_at = now()
    where owner_id = p_user_id;
    if not found then
      insert into public.user_entitlements
        (owner_id, plan, source, current_period_started_at,
         current_period_ends_at)
      values (p_user_id, v_plan, 'iap', now(), v_period_ends_at);
    end if;
    return 'applied_active_' || v_plan;
  end if;

  if exists (
    select 1 from public.store_subscription_transactions s
    where s.user_id = p_user_id
      and s.product_id <> v_product_id
      and s.status = 'active'
      and (s.expires_at is null or s.expires_at > now())
  ) then
    -- Diğer geçerli aboneliğin dönemini entitlement'a geri yaz (heal):
    -- entitlement daha önce yanlışlıkla kısalmışsa burada düzelir.
    select
      bool_or(s.expires_at is null),
      max(s.expires_at)
    into v_has_open_period, v_period_ends_at
    from public.store_subscription_transactions s
    where s.user_id = p_user_id
      and s.product_id <> v_product_id
      and s.status = 'active'
      and (s.expires_at is null or s.expires_at > now());
    update public.user_entitlements set
      plan = 'premium', source = 'iap',
      current_period_ends_at = case
        when coalesce(v_has_open_period, false) then null
        else v_period_ends_at end,
      updated_at = now()
    where owner_id = p_user_id;
    return 'ignored_other_active_subscription';
  end if;

  update public.user_entitlements set
    plan = 'free', source = 'iap',
    current_period_ends_at = p_expires_at, updated_at = now()
  where owner_id = p_user_id;
  return 'applied_downgrade_free';
end;
$$;


ALTER FUNCTION public.apply_store_subscription(p_user_id uuid, p_product_id text, p_status text, p_store text, p_environment text, p_transaction_id text, p_original_transaction_id text, p_expires_at timestamp with time zone, p_event_timestamp_ms bigint, p_event_id uuid, p_raw jsonb) OWNER TO postgres;

--
-- Name: claim_store_payment_event(text, text, uuid, text, text, text, text, text, text, bigint, jsonb, boolean); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.claim_store_payment_event(p_provider_event_id text, p_event_type text, p_app_user_id uuid, p_product_id text, p_entitlement_id text, p_transaction_id text, p_original_transaction_id text, p_environment text, p_store text, p_event_timestamp_ms bigint, p_raw_payload jsonb, p_can_process boolean) RETURNS TABLE(event_id uuid, should_process boolean, current_status text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_row public.store_payment_events%rowtype;
begin
  insert into public.store_payment_events
    (provider_event_id, event_type, app_user_id, product_id, entitlement_id,
     transaction_id, original_transaction_id, environment, store, raw_payload,
     event_timestamp_ms, processing_status, processing_attempts, locked_at)
  values
    (p_provider_event_id, p_event_type, p_app_user_id, p_product_id,
     p_entitlement_id, p_transaction_id, p_original_transaction_id,
     p_environment, p_store, p_raw_payload, p_event_timestamp_ms,
     case when p_can_process then 'processing' else 'skipped_no_secret' end,
     case when p_can_process then 1 else 0 end,
     case when p_can_process then now() else null end)
  on conflict (provider_event_id) do nothing
  returning * into v_row;

  if found then
    return query select v_row.id, p_can_process, v_row.processing_status;
    return;
  end if;

  select * into v_row
  from public.store_payment_events
  where provider_event_id = p_provider_event_id
  for update;

  if not found then
    raise exception 'store payment event claim failed';
  end if;

  if not p_can_process then
    if v_row.processing_status <> 'skipped_no_secret' then
      update public.store_payment_events
        set processing_status = 'skipped_no_secret',
            processing_error = null,
            processed_at = now(),
            locked_at = null,
            raw_payload = coalesce(p_raw_payload, raw_payload),
            event_timestamp_ms = coalesce(
              p_event_timestamp_ms,
              event_timestamp_ms
            )
      where id = v_row.id
      returning * into v_row;
    end if;
    return query select v_row.id, false, v_row.processing_status;
    return;
  end if;

  -- 'skipped_no_secret' final DEĞİLDİR: secret sonradan yapılandırılınca
  -- aynı event id'nin retry/replay'i normal işleme alınır (p_can_process
  -- true olduğunda aşağıdaki reclaim yolu locked_at=null satırı devralır).
  if v_row.processing_status in (
    'applied',
    'recorded_listing_fee_needs_confirm'
  ) or v_row.processing_status like 'ignored_%' then
    return query select v_row.id, false, v_row.processing_status;
    return;
  end if;

  if v_row.processing_status = 'processing'
     and v_row.locked_at is not null
     and v_row.locked_at > now() - interval '5 minutes' then
    return query select v_row.id, false, v_row.processing_status;
    return;
  end if;

  update public.store_payment_events
    set processing_status = 'processing',
        processing_error = null,
        processing_attempts = processing_attempts + 1,
        locked_at = now(),
        raw_payload = coalesce(p_raw_payload, raw_payload),
        event_timestamp_ms = coalesce(p_event_timestamp_ms, event_timestamp_ms)
  where id = v_row.id
  returning * into v_row;

  return query select v_row.id, true, v_row.processing_status;
end;
$$;


ALTER FUNCTION public.claim_store_payment_event(p_provider_event_id text, p_event_type text, p_app_user_id uuid, p_product_id text, p_entitlement_id text, p_transaction_id text, p_original_transaction_id text, p_environment text, p_store text, p_event_timestamp_ms bigint, p_raw_payload jsonb, p_can_process boolean) OWNER TO postgres;

--
-- Name: complete_store_payment_event(text, text, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.complete_store_payment_event(p_provider_event_id text, p_processing_status text, p_processing_error text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
begin
  update public.store_payment_events
    set processing_status = p_processing_status,
        processing_error = p_processing_error,
        processed_at = case
          when p_processing_status = 'failed' then processed_at else now() end,
        locked_at = null
  where provider_event_id = p_provider_event_id;

  if not found then
    raise exception 'store payment event not found';
  end if;
end;
$$;


ALTER FUNCTION public.complete_store_payment_event(p_provider_event_id text, p_processing_status text, p_processing_error text) OWNER TO postgres;

--
-- Name: mark_listing_fee_paid_from_store(uuid, text, uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.mark_listing_fee_paid_from_store(p_intent_id uuid, p_transaction_id text, p_event_id uuid DEFAULT NULL::uuid) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_owner uuid; v_kind text; v_listing uuid; v_status text; v_ok boolean;
begin
  select owner_id, listing_kind, listing_id, status into v_owner, v_kind, v_listing, v_status
  from public.listing_payment_intents where id = p_intent_id;
  if v_owner is null then return false; end if;
  if v_status = 'paid' then return true; end if;
  if v_status <> 'pending' then return false; end if;
  update public.listing_payment_intents set status = 'paid', provider_transaction_id = p_transaction_id,
    provider_event_id = p_event_id, confirmed_at = now() where id = p_intent_id and status = 'pending';
  v_ok := public.mark_listing_fee_paid(v_listing, 'store:' || coalesce(p_transaction_id, ''));
  return true;
end;
$$;


ALTER FUNCTION public.mark_listing_fee_paid_from_store(p_intent_id uuid, p_transaction_id text, p_event_id uuid) OWNER TO postgres;

--
-- Name: paid_business_plan(uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.paid_business_plan(p_owner_id uuid) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select case
    when coalesce(e.plan, 'free') in ('premium', 'pro')
      and (e.current_period_ends_at is null or e.current_period_ends_at > now())
      then 'premium'
    else 'free'
  end
  from (select p_owner_id as id) x
  left join public.user_entitlements e on e.owner_id = x.id;
$$;


ALTER FUNCTION public.paid_business_plan(p_owner_id uuid) OWNER TO postgres;

--
-- Name: store_normalize_product_id(text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.store_normalize_product_id(p_product_id text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select split_part(p_product_id, ':', 1);
$$;


ALTER FUNCTION public.store_normalize_product_id(p_product_id text) OWNER TO postgres;

--
-- Name: store_product_mapping(text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.store_product_mapping(p_product_id text) RETURNS TABLE(account_type text, plan text, kind text)
    LANGUAGE sql IMMUTABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select m.account_type, m.plan, m.kind from (values
    ('firinnet_premium_monthly',          null,         'premium', 'subscription'),
    ('firinnet_premium_yearly',           null,         'premium', 'subscription'),
    ('firinnet_bakery_pro_monthly',       'commercial', 'premium', 'subscription'),
    ('firinnet_bakery_premium_monthly',   'commercial', 'premium', 'subscription'),
    ('firinnet_supplier_pro_monthly',     'wholesaler', 'premium', 'subscription'),
    ('firinnet_supplier_premium_monthly', 'wholesaler', 'premium', 'subscription'),
    ('firinnet_listing_fee_50',           null,         null,      'listing_fee')
  ) as m(product_id, account_type, plan, kind)
  where m.product_id = public.store_normalize_product_id(p_product_id);
$$;


ALTER FUNCTION public.store_product_mapping(p_product_id text) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: store_payment_events; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.store_payment_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    provider text DEFAULT 'revenuecat'::text NOT NULL,
    provider_event_id text NOT NULL,
    event_type text,
    app_user_id uuid,
    product_id text,
    entitlement_id text,
    transaction_id text,
    original_transaction_id text,
    environment text,
    store text,
    raw_payload jsonb NOT NULL,
    processing_status text DEFAULT 'received'::text NOT NULL,
    processing_error text,
    received_at timestamp with time zone DEFAULT now() NOT NULL,
    processed_at timestamp with time zone,
    event_timestamp_ms bigint,
    processing_attempts integer DEFAULT 0 NOT NULL,
    locked_at timestamp with time zone
);


ALTER TABLE public.store_payment_events OWNER TO postgres;

--
-- Name: store_subscription_transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.store_subscription_transactions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    account_type text NOT NULL,
    plan text NOT NULL,
    product_id text NOT NULL,
    entitlement_id text,
    store text,
    environment text,
    transaction_id text,
    original_transaction_id text,
    status text NOT NULL,
    purchased_at timestamp with time zone,
    expires_at timestamp with time zone,
    cancelled_at timestamp with time zone,
    last_event_id uuid,
    raw_payload jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    last_event_timestamp_ms bigint,
    CONSTRAINT store_sub_acct_chk CHECK ((account_type = ANY (ARRAY['commercial'::text, 'wholesaler'::text]))),
    CONSTRAINT store_sub_plan_chk CHECK ((plan = ANY (ARRAY['pro'::text, 'premium'::text]))),
    CONSTRAINT store_sub_status_chk CHECK ((status = ANY (ARRAY['active'::text, 'expired'::text, 'cancelled'::text, 'refunded'::text, 'grace_period'::text, 'billing_issue'::text, 'unknown'::text])))
);


ALTER TABLE public.store_subscription_transactions OWNER TO postgres;

--
-- Data for Name: store_payment_events; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.store_payment_events (id, provider, provider_event_id, event_type, app_user_id, product_id, entitlement_id, transaction_id, original_transaction_id, environment, store, raw_payload, processing_status, processing_error, received_at, processed_at, event_timestamp_ms, processing_attempts, locked_at) FROM stdin;
\.


--
-- Data for Name: store_subscription_transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.store_subscription_transactions (id, user_id, account_type, plan, product_id, entitlement_id, store, environment, transaction_id, original_transaction_id, status, purchased_at, expires_at, cancelled_at, last_event_id, raw_payload, created_at, updated_at, last_event_timestamp_ms) FROM stdin;
\.


--
-- Name: store_payment_events store_payment_events_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.store_payment_events
    ADD CONSTRAINT store_payment_events_pkey PRIMARY KEY (id);


--
-- Name: store_payment_events store_payment_events_provider_event_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.store_payment_events
    ADD CONSTRAINT store_payment_events_provider_event_id_key UNIQUE (provider_event_id);


--
-- Name: store_subscription_transactions store_sub_user_product_uq; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.store_subscription_transactions
    ADD CONSTRAINT store_sub_user_product_uq UNIQUE (user_id, product_id);


--
-- Name: store_subscription_transactions store_subscription_transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.store_subscription_transactions
    ADD CONSTRAINT store_subscription_transactions_pkey PRIMARY KEY (id);


--
-- Name: store_payment_events_processing_idx; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX store_payment_events_processing_idx ON public.store_payment_events USING btree (processing_status, locked_at);


--
-- Name: store_subscription_transactions trg_store_sub_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_store_sub_updated BEFORE UPDATE ON public.store_subscription_transactions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: store_subscription_transactions store_subscription_transactions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.store_subscription_transactions
    ADD CONSTRAINT store_subscription_transactions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: store_payment_events; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.store_payment_events ENABLE ROW LEVEL SECURITY;

--
-- Name: store_subscription_transactions store_sub_select_own; Type: POLICY; Schema: public; Owner: postgres
--

CREATE POLICY store_sub_select_own ON public.store_subscription_transactions FOR SELECT TO authenticated USING ((user_id = auth.uid()));


--
-- Name: store_subscription_transactions; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.store_subscription_transactions ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

\unrestrict nEjsYzK3BPj0A2BQWAXdAWx0XNIViVoaNnRDHzbVqglcUzaEvJbaRLXXy5LuseS


-- (2) DEFAULT PRIVILEGES kaynakli yetkilerin temizligi (PUBLIC'e dokunulmaz) ---
revoke all on function public.apply_store_subscription(uuid, text, text, text, text, text, text, timestamp with time zone, bigint, uuid, jsonb) from anon, authenticated, service_role;
revoke all on function public.claim_store_payment_event(text, text, uuid, text, text, text, text, text, text, bigint, jsonb, boolean) from anon, authenticated, service_role;
revoke all on function public.complete_store_payment_event(text, text, text) from anon, authenticated, service_role;
revoke all on function public.mark_listing_fee_paid_from_store(uuid, text, uuid) from anon, authenticated, service_role;
revoke all on function public.paid_business_plan(uuid) from anon, authenticated, service_role;
revoke all on function public.store_normalize_product_id(text) from anon, authenticated, service_role;
revoke all on function public.store_product_mapping(text) from anon, authenticated, service_role;
revoke all on table public.store_payment_events from anon, authenticated, service_role;
revoke all on table public.store_subscription_transactions from anon, authenticated, service_role;

-- (3) Yedekteki ACL kayitlari birebir ---------------------------------------
--
-- PostgreSQL database dump
--

\restrict evbMjx3b8zAhrglO6Yjp6healYRDBrwUnrnwBAlKQV9GdglSpU3PGqHRlfsNbJX

-- Dumped from database version 17.6
-- Dumped by pg_dump version 18.1

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: FUNCTION apply_store_subscription(p_user_id uuid, p_product_id text, p_status text, p_store text, p_environment text, p_transaction_id text, p_original_transaction_id text, p_expires_at timestamp with time zone, p_event_timestamp_ms bigint, p_event_id uuid, p_raw jsonb); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.apply_store_subscription(p_user_id uuid, p_product_id text, p_status text, p_store text, p_environment text, p_transaction_id text, p_original_transaction_id text, p_expires_at timestamp with time zone, p_event_timestamp_ms bigint, p_event_id uuid, p_raw jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.apply_store_subscription(p_user_id uuid, p_product_id text, p_status text, p_store text, p_environment text, p_transaction_id text, p_original_transaction_id text, p_expires_at timestamp with time zone, p_event_timestamp_ms bigint, p_event_id uuid, p_raw jsonb) TO service_role;


--
-- Name: FUNCTION claim_store_payment_event(p_provider_event_id text, p_event_type text, p_app_user_id uuid, p_product_id text, p_entitlement_id text, p_transaction_id text, p_original_transaction_id text, p_environment text, p_store text, p_event_timestamp_ms bigint, p_raw_payload jsonb, p_can_process boolean); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.claim_store_payment_event(p_provider_event_id text, p_event_type text, p_app_user_id uuid, p_product_id text, p_entitlement_id text, p_transaction_id text, p_original_transaction_id text, p_environment text, p_store text, p_event_timestamp_ms bigint, p_raw_payload jsonb, p_can_process boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.claim_store_payment_event(p_provider_event_id text, p_event_type text, p_app_user_id uuid, p_product_id text, p_entitlement_id text, p_transaction_id text, p_original_transaction_id text, p_environment text, p_store text, p_event_timestamp_ms bigint, p_raw_payload jsonb, p_can_process boolean) TO service_role;


--
-- Name: FUNCTION complete_store_payment_event(p_provider_event_id text, p_processing_status text, p_processing_error text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.complete_store_payment_event(p_provider_event_id text, p_processing_status text, p_processing_error text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.complete_store_payment_event(p_provider_event_id text, p_processing_status text, p_processing_error text) TO service_role;


--
-- Name: FUNCTION mark_listing_fee_paid_from_store(p_intent_id uuid, p_transaction_id text, p_event_id uuid); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.mark_listing_fee_paid_from_store(p_intent_id uuid, p_transaction_id text, p_event_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.mark_listing_fee_paid_from_store(p_intent_id uuid, p_transaction_id text, p_event_id uuid) TO service_role;


--
-- Name: FUNCTION paid_business_plan(p_owner_id uuid); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.paid_business_plan(p_owner_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.paid_business_plan(p_owner_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.paid_business_plan(p_owner_id uuid) TO service_role;


--
-- Name: FUNCTION store_normalize_product_id(p_product_id text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.store_normalize_product_id(p_product_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.store_normalize_product_id(p_product_id text) TO authenticated;
GRANT ALL ON FUNCTION public.store_normalize_product_id(p_product_id text) TO service_role;


--
-- Name: FUNCTION store_product_mapping(p_product_id text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.store_product_mapping(p_product_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.store_product_mapping(p_product_id text) TO authenticated;
GRANT ALL ON FUNCTION public.store_product_mapping(p_product_id text) TO service_role;


--
-- Name: TABLE store_payment_events; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.store_payment_events TO service_role;


--
-- Name: TABLE store_subscription_transactions; Type: ACL; Schema: public; Owner: postgres
--

GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.store_subscription_transactions TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.store_subscription_transactions TO authenticated;
GRANT ALL ON TABLE public.store_subscription_transactions TO service_role;


--
-- PostgreSQL database dump complete
--

\unrestrict evbMjx3b8zAhrglO6Yjp6healYRDBrwUnrnwBAlKQV9GdglSpU3PGqHRlfsNbJX


-- (6) Son kontrol: baslangic envanteriyle birebir (fark -> RAISE -> tum islem geri alinir) --
set client_min_messages = notice;
select pg_catalog.set_config('search_path', '', true), pg_catalog.set_config('timezone', 'UTC', true);
create temp table p5_exp (x text not null) on commit drop;
insert into p5_exp (x) values
  ('fnx|public.apply_store_subscription(uuid,text,text,text,text,text,text,timestamp with time zone,bigint,uuid,jsonb)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.apply_store_subscription(uuid,text,text,text,text,text,text,timestamp with time zone,bigint,uuid,jsonb)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.claim_store_payment_event(text,text,uuid,text,text,text,text,text,text,bigint,jsonb,boolean)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.claim_store_payment_event(text,text,uuid,text,text,text,text,text,text,bigint,jsonb,boolean)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.complete_store_payment_event(text,text,text)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.complete_store_payment_event(text,text,text)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.mark_listing_fee_paid_from_store(uuid,text,uuid)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.mark_listing_fee_paid_from_store(uuid,text,uuid)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.paid_business_plan(uuid)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.paid_business_plan(uuid)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.paid_business_plan(uuid)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.store_normalize_product_id(text)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.store_normalize_product_id(text)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.store_normalize_product_id(text)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.store_product_mapping(text)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.store_product_mapping(text)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.store_product_mapping(text)|service_role|EXECUTE|postgres|false'),
  ('own|fn|public.apply_store_subscription(uuid,text,text,text,text,text,text,timestamp with time zone,bigint,uuid,jsonb)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.claim_store_payment_event(text,text,uuid,text,text,text,text,text,text,bigint,jsonb,boolean)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.complete_store_payment_event(text,text,text)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.mark_listing_fee_paid_from_store(uuid,text,uuid)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.paid_business_plan(uuid)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.store_normalize_product_id(text)|postgres|secdef=false|search_path=""'),
  ('own|fn|public.store_product_mapping(text)|postgres|secdef=true|search_path=""'),
  ('own|rel|public.store_payment_events|postgres|rls=true|force=false'),
  ('own|rel|public.store_subscription_transactions|postgres|rls=true|force=false'),
  ('tbl|public.store_payment_events|postgres|DELETE|postgres|false'),
  ('tbl|public.store_payment_events|postgres|INSERT|postgres|false'),
  ('tbl|public.store_payment_events|postgres|MAINTAIN|postgres|false'),
  ('tbl|public.store_payment_events|postgres|REFERENCES|postgres|false'),
  ('tbl|public.store_payment_events|postgres|SELECT|postgres|false'),
  ('tbl|public.store_payment_events|postgres|TRIGGER|postgres|false'),
  ('tbl|public.store_payment_events|postgres|TRUNCATE|postgres|false'),
  ('tbl|public.store_payment_events|postgres|UPDATE|postgres|false'),
  ('tbl|public.store_payment_events|service_role|DELETE|postgres|false'),
  ('tbl|public.store_payment_events|service_role|INSERT|postgres|false'),
  ('tbl|public.store_payment_events|service_role|MAINTAIN|postgres|false'),
  ('tbl|public.store_payment_events|service_role|REFERENCES|postgres|false'),
  ('tbl|public.store_payment_events|service_role|SELECT|postgres|false'),
  ('tbl|public.store_payment_events|service_role|TRIGGER|postgres|false'),
  ('tbl|public.store_payment_events|service_role|TRUNCATE|postgres|false'),
  ('tbl|public.store_payment_events|service_role|UPDATE|postgres|false'),
  ('tbl|public.store_subscription_transactions|anon|MAINTAIN|postgres|false'),
  ('tbl|public.store_subscription_transactions|anon|REFERENCES|postgres|false'),
  ('tbl|public.store_subscription_transactions|anon|TRIGGER|postgres|false'),
  ('tbl|public.store_subscription_transactions|anon|TRUNCATE|postgres|false'),
  ('tbl|public.store_subscription_transactions|authenticated|MAINTAIN|postgres|false'),
  ('tbl|public.store_subscription_transactions|authenticated|REFERENCES|postgres|false'),
  ('tbl|public.store_subscription_transactions|authenticated|SELECT|postgres|false'),
  ('tbl|public.store_subscription_transactions|authenticated|TRIGGER|postgres|false'),
  ('tbl|public.store_subscription_transactions|authenticated|TRUNCATE|postgres|false'),
  ('tbl|public.store_subscription_transactions|postgres|DELETE|postgres|false'),
  ('tbl|public.store_subscription_transactions|postgres|INSERT|postgres|false'),
  ('tbl|public.store_subscription_transactions|postgres|MAINTAIN|postgres|false'),
  ('tbl|public.store_subscription_transactions|postgres|REFERENCES|postgres|false'),
  ('tbl|public.store_subscription_transactions|postgres|SELECT|postgres|false'),
  ('tbl|public.store_subscription_transactions|postgres|TRIGGER|postgres|false'),
  ('tbl|public.store_subscription_transactions|postgres|TRUNCATE|postgres|false'),
  ('tbl|public.store_subscription_transactions|postgres|UPDATE|postgres|false'),
  ('tbl|public.store_subscription_transactions|service_role|DELETE|postgres|false'),
  ('tbl|public.store_subscription_transactions|service_role|INSERT|postgres|false'),
  ('tbl|public.store_subscription_transactions|service_role|MAINTAIN|postgres|false'),
  ('tbl|public.store_subscription_transactions|service_role|REFERENCES|postgres|false'),
  ('tbl|public.store_subscription_transactions|service_role|SELECT|postgres|false'),
  ('tbl|public.store_subscription_transactions|service_role|TRIGGER|postgres|false'),
  ('tbl|public.store_subscription_transactions|service_role|TRUNCATE|postgres|false'),
  ('tbl|public.store_subscription_transactions|service_role|UPDATE|postgres|false');
create temp table p5_cur on commit drop as
select x from (
  select 'fnx|' || p.oid::regprocedure::text || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text as x
    from pg_proc p cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
    where p.pronamespace = 'public'::regnamespace and p.proname in ('apply_store_subscription', 'claim_store_payment_event', 'complete_store_payment_event', 'mark_listing_fee_paid_from_store', 'store_product_mapping', 'store_normalize_product_id', 'paid_business_plan')
  union all
  select 'own|fn|' || p.oid::regprocedure::text || '|' || pg_get_userbyid(p.proowner) || '|secdef=' || p.prosecdef::text || '|' || coalesce(array_to_string(p.proconfig, ';'), '')
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('apply_store_subscription', 'claim_store_payment_event', 'complete_store_payment_event', 'mark_listing_fee_paid_from_store', 'store_product_mapping', 'store_normalize_product_id', 'paid_business_plan')
  union all
  select 'tbl|' || c.oid::regclass::text || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text
    from pg_class c cross join lateral aclexplode(coalesce(c.relacl, acldefault('r'::"char", c.relowner))) a
    where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and c.relname in ('store_payment_events', 'store_subscription_transactions')
  union all
  select 'own|rel|' || c.oid::regclass::text || '|' || pg_get_userbyid(c.relowner) || '|rls=' || c.relrowsecurity::text || '|force=' || c.relforcerowsecurity::text
    from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and c.relname in ('store_payment_events', 'store_subscription_transactions')
  union all
  select 'colacl|' || c.oid::regclass::text || '.' || t.attname || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text
    from pg_attribute t join pg_class c on c.oid = t.attrelid cross join lateral aclexplode(t.attacl) a
    where c.relnamespace = 'public'::regnamespace and t.attacl is not null and c.relname in ('store_payment_events', 'store_subscription_transactions')
  union all
  select 'cfg|' || key || '|' || value::text || '|' || updated_at::text from public.app_runtime_config where key in ('')
) s;
do $p5chk$
declare v_miss text; v_extra text; n_fn int; n_tbl int;
begin
  select count(*) into n_fn from pg_catalog.pg_proc where pronamespace = 'public'::regnamespace and proname in ('apply_store_subscription', 'claim_store_payment_event', 'complete_store_payment_event', 'mark_listing_fee_paid_from_store', 'store_product_mapping', 'store_normalize_product_id', 'paid_business_plan');
  select count(*) into n_tbl from pg_catalog.pg_class where relnamespace = 'public'::regnamespace and relkind in ('r', 'p') and relname in ('store_payment_events', 'store_subscription_transactions');
  if n_fn <> 7 or n_tbl <> 2 then
    raise exception '5A rollback son kontrol: fonksiyon %/7, tablo %/2', n_fn, n_tbl;
  end if;
  select string_agg(x, ' ; ' order by x) into v_miss from (select x from pg_temp.p5_exp except select x from pg_temp.p5_cur) z;
  select string_agg(x, ' ; ' order by x) into v_extra from (select x from pg_temp.p5_cur except select x from pg_temp.p5_exp) z;
  if v_miss is not null or v_extra is not null then
    raise exception '5A rollback son kontrol: yetki/sahiplik/ayar farki. eksik=[%] fazla=[%]', coalesce(v_miss, ''), coalesce(v_extra, '');
  end if;
  raise notice '5A rollback son kontrol GECTI: % satir birebir (EXECUTE, tablo, kolon, PUBLIC, sahiplik, ayar)', (select count(*) from pg_temp.p5_exp);
end
$p5chk$;

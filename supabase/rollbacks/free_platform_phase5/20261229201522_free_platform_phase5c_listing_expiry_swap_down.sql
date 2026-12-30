-- FirinNet Asama 5C ROLLBACK. URETILDI (elle duzenleme): p5_render_rollback.ps1
-- Kaynak yedek: C:\Users\trult\FirinNetBackups\firinnet_20261228_143547\db.dump
-- db.dump SHA256: F2B5CC589EF1B5578FD278B7C7A243C0FBADD81993C9292DEA42DFA7399B8342
-- Calistirma: firinnet_phase5_rollback.ps1 -Stage 5C  (psql -X -1 -v ON_ERROR_STOP=1 -f; TEK ISLEM)
-- Geri yuklenen: 8 fonksiyon, 1 tablo, 2 ayar; nesne kaydi 18, ACL kaydi 9

-- (0) Durum korumasi
do $p5guard$
begin
  if to_regprocedure('public.normalize_listing_expiry()') is null then
    raise exception '5C rollback durdu: 5C uygulanmis gorunmuyor (normalize_listing_expiry yok)';
  end if;
  if to_regclass('public.listing_payment_intents') is not null or to_regprocedure('public.normalize_listing_fee()') is not null then
    raise exception '5C rollback durdu: ilan ucreti nesneleri zaten var (5C geri alinmis)';
  end if;  if exists (select 1 from public.app_runtime_config where key in ('listing_free_until', 'listing_payments_enabled')) then
    raise exception '5C rollback durdu: geri yuklenecek ayar anahtari zaten var';
  end if;
end
$p5guard$;

-- (1) Yedekten nesneler (ACL kayitlari haric) ------------------------------
--
-- PostgreSQL database dump
--

\restrict j7TcjDWoflBGcsMDl2IBdnhhSdV09raltdfXZowExFC1OVWd6Nslxw1oj3qrNPb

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
-- Name: can_publish_listing_without_payment(uuid, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.can_publish_listing_without_payment(p_owner_id uuid, p_listing_type text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$ select public.get_listing_fee_amount_cents(p_owner_id, p_listing_type) = 0; $$;


ALTER FUNCTION public.can_publish_listing_without_payment(p_owner_id uuid, p_listing_type text) OWNER TO postgres;

--
-- Name: create_listing_payment_intent(text, uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.create_listing_payment_intent(p_listing_kind text, p_listing_id uuid) RETURNS TABLE(intent_id uuid, product_id text, amount_cents integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_uid uuid := auth.uid();
  v_owner uuid;
  v_fee_status text;
  v_existing uuid;
  v_new uuid;
begin
  if v_uid is null then raise exception 'auth required'; end if;
  if not public.is_listing_payment_enabled() then
    raise exception 'listing payments disabled';
  end if;
  if p_listing_kind not in ('job_offer', 'market') then
    raise exception 'invalid listing kind';
  end if;

  if p_listing_kind = 'job_offer' then
    select owner_id, fee_status into v_owner, v_fee_status
    from public.job_offer_posts where id = p_listing_id;
  else
    select owner_id, fee_status into v_owner, v_fee_status
    from public.market_listings where id = p_listing_id;
  end if;

  if v_owner is null then raise exception 'listing not found'; end if;
  if v_owner <> v_uid then raise exception 'not listing owner'; end if;
  if v_fee_status <> 'pending' then
    raise exception 'listing not awaiting payment';
  end if;

  select id into v_existing from public.listing_payment_intents
  where owner_id = v_uid and listing_id = p_listing_id and status = 'pending'
  order by created_at desc limit 1;

  if v_existing is not null then
    return query select v_existing, 'firinnet_listing_fee_50'::text, 5000;
    return;
  end if;

  insert into public.listing_payment_intents
    (owner_id, listing_kind, listing_id)
  values (v_uid, p_listing_kind, p_listing_id)
  returning id into v_new;

  return query select v_new, 'firinnet_listing_fee_50'::text, 5000;
end;
$$;


ALTER FUNCTION public.create_listing_payment_intent(p_listing_kind text, p_listing_id uuid) OWNER TO postgres;

--
-- Name: get_listing_fee_amount_cents(uuid, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_listing_fee_amount_cents(p_owner_id uuid, p_listing_type text) RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select 0;
$$;


ALTER FUNCTION public.get_listing_fee_amount_cents(p_owner_id uuid, p_listing_type text) OWNER TO postgres;

--
-- Name: is_listing_fee_required(uuid, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.is_listing_fee_required(p_owner_id uuid, p_listing_type text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$ select public.get_listing_fee_amount_cents(p_owner_id, p_listing_type) > 0; $$;


ALTER FUNCTION public.is_listing_fee_required(p_owner_id uuid, p_listing_type text) OWNER TO postgres;

--
-- Name: is_listing_payment_enabled(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.is_listing_payment_enabled() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select false;
$$;


ALTER FUNCTION public.is_listing_payment_enabled() OWNER TO postgres;

--
-- Name: mark_listing_fee_paid(uuid, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.mark_listing_fee_paid(p_listing_id uuid, p_payment_reference text DEFAULT NULL::text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_done int := 0;
begin
  perform set_config('app.listing_fee_admin', 'on', true);
  update public.job_offer_posts
    set fee_status = 'paid', paid_at = now(),
        payment_reference = nullif(p_payment_reference, '')
    where id = p_listing_id and fee_status = 'pending';
  get diagnostics v_done = row_count;
  if v_done = 0 then
    update public.market_listings
      set fee_status = 'paid', paid_at = now(),
          payment_reference = nullif(p_payment_reference, '')
      where id = p_listing_id and fee_status = 'pending';
    get diagnostics v_done = row_count;
  end if;
  perform set_config('app.listing_fee_admin', 'off', true);
  return v_done > 0;
end;
$$;


ALTER FUNCTION public.mark_listing_fee_paid(p_listing_id uuid, p_payment_reference text) OWNER TO postgres;

--
-- Name: my_listing_fee(text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.my_listing_fee(p_listing_type text) RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$ select public.get_listing_fee_amount_cents(auth.uid(), p_listing_type); $$;


ALTER FUNCTION public.my_listing_fee(p_listing_type text) OWNER TO postgres;

--
-- Name: normalize_listing_fee(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.normalize_listing_fee() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_kind text;
  v_fee int;
  v_days int;
begin
  if current_setting('app.listing_fee_admin', true) = 'on' then
    return new;
  end if;

  v_kind := case tg_table_name
    when 'job_offer_posts' then 'job_offer'
    when 'market_listings' then 'market'
    else 'market'
  end;
  v_days := public.app_config_int('listing_max_active_days', 30);

  if tg_op = 'INSERT' then
    v_fee := public.get_listing_fee_amount_cents(new.owner_id, v_kind);
    -- Client expires_at degeri guvenilmez; yeni ilanin suresini server belirler.
    new.expires_at := now() + make_interval(days => v_days);
    new.fee_currency := 'TRY';
    new.paid_at := null;
    new.payment_reference := null;
    if v_fee = 0 then
      new.fee_required := false;
      new.fee_amount_cents := 0;
      new.fee_status := case
        when public.is_listing_payment_enabled() then 'not_required'
        else 'waived'
      end;
    else
      new.fee_required := true;
      new.fee_amount_cents := v_fee;
      new.fee_status := 'pending';
    end if;
    return new;
  end if;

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


ALTER FUNCTION public.normalize_listing_fee() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: listing_payment_intents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.listing_payment_intents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    owner_id uuid NOT NULL,
    listing_kind text NOT NULL,
    listing_id uuid NOT NULL,
    product_id text DEFAULT 'firinnet_listing_fee_50'::text NOT NULL,
    amount_cents integer DEFAULT 5000 NOT NULL,
    currency text DEFAULT 'TRY'::text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    provider text DEFAULT 'revenuecat'::text NOT NULL,
    provider_transaction_id text,
    provider_event_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    confirmed_at timestamp with time zone,
    expires_at timestamp with time zone,
    raw_payload jsonb,
    CONSTRAINT lpi_amount_chk CHECK ((amount_cents = 5000)),
    CONSTRAINT lpi_kind_chk CHECK ((listing_kind = ANY (ARRAY['job_offer'::text, 'market'::text]))),
    CONSTRAINT lpi_product_chk CHECK ((product_id = 'firinnet_listing_fee_50'::text)),
    CONSTRAINT lpi_status_chk CHECK ((status = ANY (ARRAY['pending'::text, 'paid'::text, 'expired'::text, 'cancelled'::text, 'failed'::text, 'refunded'::text])))
);


ALTER TABLE public.listing_payment_intents OWNER TO postgres;

--
-- Data for Name: listing_payment_intents; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.listing_payment_intents (id, owner_id, listing_kind, listing_id, product_id, amount_cents, currency, status, provider, provider_transaction_id, provider_event_id, created_at, confirmed_at, expires_at, raw_payload) FROM stdin;
\.


--
-- Name: listing_payment_intents listing_payment_intents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.listing_payment_intents
    ADD CONSTRAINT listing_payment_intents_pkey PRIMARY KEY (id);


--
-- Name: listing_payment_intents listing_payment_intents_provider_transaction_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.listing_payment_intents
    ADD CONSTRAINT listing_payment_intents_provider_transaction_id_key UNIQUE (provider_transaction_id);


--
-- Name: lpi_owner_listing_idx; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX lpi_owner_listing_idx ON public.listing_payment_intents USING btree (owner_id, listing_id, status);


--
-- Name: job_offer_posts trg_normalize_listing_fee; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_normalize_listing_fee BEFORE INSERT OR UPDATE ON public.job_offer_posts FOR EACH ROW EXECUTE FUNCTION public.normalize_listing_fee();


--
-- Name: market_listings trg_normalize_listing_fee; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_normalize_listing_fee BEFORE INSERT OR UPDATE ON public.market_listings FOR EACH ROW EXECUTE FUNCTION public.normalize_listing_fee();


--
-- Name: listing_payment_intents listing_payment_intents_owner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.listing_payment_intents
    ADD CONSTRAINT listing_payment_intents_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: listing_payment_intents; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.listing_payment_intents ENABLE ROW LEVEL SECURITY;

--
-- Name: listing_payment_intents lpi_select_own; Type: POLICY; Schema: public; Owner: postgres
--

CREATE POLICY lpi_select_own ON public.listing_payment_intents FOR SELECT TO authenticated USING ((owner_id = auth.uid()));


--
-- PostgreSQL database dump complete
--

\unrestrict j7TcjDWoflBGcsMDl2IBdnhhSdV09raltdfXZowExFC1OVWd6Nslxw1oj3qrNPb


-- (2) DEFAULT PRIVILEGES kaynakli yetkilerin temizligi (PUBLIC'e dokunulmaz) ---
revoke all on function public.can_publish_listing_without_payment(uuid, text) from anon, authenticated, service_role;
revoke all on function public.create_listing_payment_intent(text, uuid) from anon, authenticated, service_role;
revoke all on function public.get_listing_fee_amount_cents(uuid, text) from anon, authenticated, service_role;
revoke all on function public.is_listing_fee_required(uuid, text) from anon, authenticated, service_role;
revoke all on function public.is_listing_payment_enabled() from anon, authenticated, service_role;
revoke all on function public.mark_listing_fee_paid(uuid, text) from anon, authenticated, service_role;
revoke all on function public.my_listing_fee(text) from anon, authenticated, service_role;
revoke all on function public.normalize_listing_fee() from anon, authenticated, service_role;
revoke all on table public.listing_payment_intents from anon, authenticated, service_role;

-- (3) Yedekteki ACL kayitlari birebir ---------------------------------------
--
-- PostgreSQL database dump
--

\restrict UTwPVVy2Xbfhuxwc446w1u1obsfKCACaKl9o5NoD3Rcu7PDujbJ2XdBONZxtPRe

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
-- Name: FUNCTION can_publish_listing_without_payment(p_owner_id uuid, p_listing_type text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.can_publish_listing_without_payment(p_owner_id uuid, p_listing_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.can_publish_listing_without_payment(p_owner_id uuid, p_listing_type text) TO authenticated;


--
-- Name: FUNCTION create_listing_payment_intent(p_listing_kind text, p_listing_id uuid); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.create_listing_payment_intent(p_listing_kind text, p_listing_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_listing_payment_intent(p_listing_kind text, p_listing_id uuid) TO authenticated;


--
-- Name: FUNCTION get_listing_fee_amount_cents(p_owner_id uuid, p_listing_type text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.get_listing_fee_amount_cents(p_owner_id uuid, p_listing_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_listing_fee_amount_cents(p_owner_id uuid, p_listing_type text) TO authenticated;
GRANT ALL ON FUNCTION public.get_listing_fee_amount_cents(p_owner_id uuid, p_listing_type text) TO service_role;


--
-- Name: FUNCTION is_listing_fee_required(p_owner_id uuid, p_listing_type text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.is_listing_fee_required(p_owner_id uuid, p_listing_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_listing_fee_required(p_owner_id uuid, p_listing_type text) TO authenticated;


--
-- Name: FUNCTION is_listing_payment_enabled(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.is_listing_payment_enabled() FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_listing_payment_enabled() TO authenticated;
GRANT ALL ON FUNCTION public.is_listing_payment_enabled() TO service_role;


--
-- Name: FUNCTION mark_listing_fee_paid(p_listing_id uuid, p_payment_reference text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.mark_listing_fee_paid(p_listing_id uuid, p_payment_reference text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.mark_listing_fee_paid(p_listing_id uuid, p_payment_reference text) TO service_role;


--
-- Name: FUNCTION my_listing_fee(p_listing_type text); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.my_listing_fee(p_listing_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.my_listing_fee(p_listing_type text) TO authenticated;


--
-- Name: FUNCTION normalize_listing_fee(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.normalize_listing_fee() FROM PUBLIC;


--
-- Name: TABLE listing_payment_intents; Type: ACL; Schema: public; Owner: postgres
--

GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.listing_payment_intents TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.listing_payment_intents TO authenticated;
GRANT ALL ON TABLE public.listing_payment_intents TO service_role;


--
-- PostgreSQL database dump complete
--

\unrestrict UTwPVVy2Xbfhuxwc446w1u1obsfKCACaKl9o5NoD3Rcu7PDujbJ2XdBONZxtPRe


-- (4) Ayarlar (deger + updated_at yedekteki gibi) --------------------------
insert into public.app_runtime_config (key, value, updated_at) values ('listing_free_until', $p5v$"2027-09-23T00:00:00Z"$p5v$::jsonb, '2026-09-24 17:10:48.030092+00'::timestamptz);
insert into public.app_runtime_config (key, value, updated_at) values ('listing_payments_enabled', $p5v$false$p5v$::jsonb, '2026-09-24 17:10:48.030092+00'::timestamptz);

-- (5) Eski trigger (1)'de geri geldi; yeni sure trigger'i simdi kalkar (korumasiz an yok).
drop trigger trg_normalize_listing_expiry on public.job_offer_posts;
drop trigger trg_normalize_listing_expiry on public.market_listings;
drop function public.normalize_listing_expiry();
-- (6) Son kontrol: baslangic envanteriyle birebir (fark -> RAISE -> tum islem geri alinir) --
set client_min_messages = notice;
select pg_catalog.set_config('search_path', '', true), pg_catalog.set_config('timezone', 'UTC', true);
create temp table p5_exp (x text not null) on commit drop;
insert into p5_exp (x) values
  ('cfg|listing_free_until|"2027-09-23T00:00:00Z"|2026-09-24 17:10:48.030092+00'),
  ('cfg|listing_payments_enabled|false|2026-09-24 17:10:48.030092+00'),
  ('fnx|public.can_publish_listing_without_payment(uuid,text)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.can_publish_listing_without_payment(uuid,text)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.create_listing_payment_intent(text,uuid)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.create_listing_payment_intent(text,uuid)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.get_listing_fee_amount_cents(uuid,text)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.get_listing_fee_amount_cents(uuid,text)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.get_listing_fee_amount_cents(uuid,text)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.is_listing_fee_required(uuid,text)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.is_listing_fee_required(uuid,text)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.is_listing_payment_enabled()|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.is_listing_payment_enabled()|postgres|EXECUTE|postgres|false'),
  ('fnx|public.is_listing_payment_enabled()|service_role|EXECUTE|postgres|false'),
  ('fnx|public.mark_listing_fee_paid(uuid,text)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.mark_listing_fee_paid(uuid,text)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.my_listing_fee(text)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.my_listing_fee(text)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.normalize_listing_fee()|postgres|EXECUTE|postgres|false'),
  ('own|fn|public.can_publish_listing_without_payment(uuid,text)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.create_listing_payment_intent(text,uuid)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.get_listing_fee_amount_cents(uuid,text)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.is_listing_fee_required(uuid,text)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.is_listing_payment_enabled()|postgres|secdef=true|search_path=""'),
  ('own|fn|public.mark_listing_fee_paid(uuid,text)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.my_listing_fee(text)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.normalize_listing_fee()|postgres|secdef=true|search_path=""'),
  ('own|rel|public.listing_payment_intents|postgres|rls=true|force=false'),
  ('tbl|public.listing_payment_intents|anon|MAINTAIN|postgres|false'),
  ('tbl|public.listing_payment_intents|anon|REFERENCES|postgres|false'),
  ('tbl|public.listing_payment_intents|anon|TRIGGER|postgres|false'),
  ('tbl|public.listing_payment_intents|anon|TRUNCATE|postgres|false'),
  ('tbl|public.listing_payment_intents|authenticated|MAINTAIN|postgres|false'),
  ('tbl|public.listing_payment_intents|authenticated|REFERENCES|postgres|false'),
  ('tbl|public.listing_payment_intents|authenticated|SELECT|postgres|false'),
  ('tbl|public.listing_payment_intents|authenticated|TRIGGER|postgres|false'),
  ('tbl|public.listing_payment_intents|authenticated|TRUNCATE|postgres|false'),
  ('tbl|public.listing_payment_intents|postgres|DELETE|postgres|false'),
  ('tbl|public.listing_payment_intents|postgres|INSERT|postgres|false'),
  ('tbl|public.listing_payment_intents|postgres|MAINTAIN|postgres|false'),
  ('tbl|public.listing_payment_intents|postgres|REFERENCES|postgres|false'),
  ('tbl|public.listing_payment_intents|postgres|SELECT|postgres|false'),
  ('tbl|public.listing_payment_intents|postgres|TRIGGER|postgres|false'),
  ('tbl|public.listing_payment_intents|postgres|TRUNCATE|postgres|false'),
  ('tbl|public.listing_payment_intents|postgres|UPDATE|postgres|false'),
  ('tbl|public.listing_payment_intents|service_role|DELETE|postgres|false'),
  ('tbl|public.listing_payment_intents|service_role|INSERT|postgres|false'),
  ('tbl|public.listing_payment_intents|service_role|MAINTAIN|postgres|false'),
  ('tbl|public.listing_payment_intents|service_role|REFERENCES|postgres|false'),
  ('tbl|public.listing_payment_intents|service_role|SELECT|postgres|false'),
  ('tbl|public.listing_payment_intents|service_role|TRIGGER|postgres|false'),
  ('tbl|public.listing_payment_intents|service_role|TRUNCATE|postgres|false'),
  ('tbl|public.listing_payment_intents|service_role|UPDATE|postgres|false');
create temp table p5_cur on commit drop as
select x from (
  select 'fnx|' || p.oid::regprocedure::text || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text as x
    from pg_proc p cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
    where p.pronamespace = 'public'::regnamespace and p.proname in ('normalize_listing_fee', 'can_publish_listing_without_payment', 'my_listing_fee', 'is_listing_fee_required', 'get_listing_fee_amount_cents', 'create_listing_payment_intent', 'mark_listing_fee_paid', 'is_listing_payment_enabled')
  union all
  select 'own|fn|' || p.oid::regprocedure::text || '|' || pg_get_userbyid(p.proowner) || '|secdef=' || p.prosecdef::text || '|' || coalesce(array_to_string(p.proconfig, ';'), '')
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('normalize_listing_fee', 'can_publish_listing_without_payment', 'my_listing_fee', 'is_listing_fee_required', 'get_listing_fee_amount_cents', 'create_listing_payment_intent', 'mark_listing_fee_paid', 'is_listing_payment_enabled')
  union all
  select 'tbl|' || c.oid::regclass::text || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text
    from pg_class c cross join lateral aclexplode(coalesce(c.relacl, acldefault('r'::"char", c.relowner))) a
    where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and c.relname in ('listing_payment_intents')
  union all
  select 'own|rel|' || c.oid::regclass::text || '|' || pg_get_userbyid(c.relowner) || '|rls=' || c.relrowsecurity::text || '|force=' || c.relforcerowsecurity::text
    from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and c.relname in ('listing_payment_intents')
  union all
  select 'colacl|' || c.oid::regclass::text || '.' || t.attname || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text
    from pg_attribute t join pg_class c on c.oid = t.attrelid cross join lateral aclexplode(t.attacl) a
    where c.relnamespace = 'public'::regnamespace and t.attacl is not null and c.relname in ('listing_payment_intents')
  union all
  select 'cfg|' || key || '|' || value::text || '|' || updated_at::text from public.app_runtime_config where key in ('listing_free_until', 'listing_payments_enabled')
) s;
do $p5chk$
declare v_miss text; v_extra text; n_fn int; n_tbl int;
begin
  select count(*) into n_fn from pg_catalog.pg_proc where pronamespace = 'public'::regnamespace and proname in ('normalize_listing_fee', 'can_publish_listing_without_payment', 'my_listing_fee', 'is_listing_fee_required', 'get_listing_fee_amount_cents', 'create_listing_payment_intent', 'mark_listing_fee_paid', 'is_listing_payment_enabled');
  select count(*) into n_tbl from pg_catalog.pg_class where relnamespace = 'public'::regnamespace and relkind in ('r', 'p') and relname in ('listing_payment_intents');
  if n_fn <> 8 or n_tbl <> 1 then
    raise exception '5C rollback son kontrol: fonksiyon %/8, tablo %/1', n_fn, n_tbl;
  end if;
  select string_agg(x, ' ; ' order by x) into v_miss from (select x from pg_temp.p5_exp except select x from pg_temp.p5_cur) z;
  select string_agg(x, ' ; ' order by x) into v_extra from (select x from pg_temp.p5_cur except select x from pg_temp.p5_exp) z;
  if v_miss is not null or v_extra is not null then
    raise exception '5C rollback son kontrol: yetki/sahiplik/ayar farki. eksik=[%] fazla=[%]', coalesce(v_miss, ''), coalesce(v_extra, '');
  end if;
  raise notice '5C rollback son kontrol GECTI: % satir birebir (EXECUTE, tablo, kolon, PUBLIC, sahiplik, ayar)', (select count(*) from pg_temp.p5_exp);
end
$p5chk$;
do $p5trg$
begin
  if (select count(*) from pg_catalog.pg_trigger where tgname = 'trg_normalize_listing_fee'
        and tgrelid in ('public.job_offer_posts'::regclass, 'public.market_listings'::regclass)) <> 2 then
    raise exception '5C rollback son kontrol: eski ucret trigger''i 2/2 degil';
  end if;
  if exists (select 1 from pg_catalog.pg_trigger where tgname = 'trg_normalize_listing_expiry')
     or to_regprocedure('public.normalize_listing_expiry()') is not null then
    raise exception '5C rollback son kontrol: yeni sure trigger''i/fonksiyonu hala duruyor';
  end if;
end
$p5trg$;

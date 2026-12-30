-- FirinNet Asama 5B ROLLBACK. URETILDI (elle duzenleme): p5_render_rollback.ps1
-- Kaynak yedek: C:\Users\trult\FirinNetBackups\firinnet_20261228_143547\db.dump
-- db.dump SHA256: F2B5CC589EF1B5578FD278B7C7A243C0FBADD81993C9292DEA42DFA7399B8342
-- Calistirma: firinnet_phase5_rollback.ps1 -Stage 5B  (psql -X -1 -v ON_ERROR_STOP=1 -f; TEK ISLEM)
-- Geri yuklenen: 11 fonksiyon, 0 tablo, 6 ayar; nesne kaydi 11, ACL kaydi 11

-- (0) Durum korumasi
do $p5guard$
begin
  if to_regclass('public.listing_payment_intents') is null then
    raise exception '5B rollback durdu: once 5C geri alinmali (listing_payment_intents yok)';
  end if;
  if to_regprocedure('public.is_launch_promo_active(uuid)') is not null then
    raise exception '5B rollback durdu: lansman fonksiyonlari zaten var (5B uygulanmamis ya da geri alinmis)';
  end if;  if exists (select 1 from public.app_runtime_config where key in ('commercial_launch_start', 'commercial_launch_price_until', 'individual_launch_free_until', 'supplier_launch_free_start', 'supplier_launch_free_until', 'supplier_paid_packages_published')) then
    raise exception '5B rollback durdu: geri yuklenecek ayar anahtari zaten var';
  end if;
end
$p5guard$;

-- (1) Yedekten nesneler (ACL kayitlari haric) ------------------------------
--
-- PostgreSQL database dump
--

\restrict cKbYQM91mEvIgRrc0Toe27ch7czTbpTj9WanR293YbzvYgxSRSciEvxH4u9h3tC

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
-- Name: commercial_launch_free_start(uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.commercial_launch_free_start(p_owner_id uuid) RETURNS timestamp with time zone
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_launch timestamptz := public.commercial_launch_start();
  v_created timestamptz;
begin
  if v_launch is null then return null; end if;
  if not exists (
    select 1 from public.profiles p
    where p.id = p_owner_id and p.account_type = 'commercial'
  ) then
    return null;
  end if;
  select u.created_at into v_created from auth.users u
  where u.id = p_owner_id;
  if v_created is null then return null; end if;
  return greatest(v_created, v_launch);
end;
$$;


ALTER FUNCTION public.commercial_launch_free_start(p_owner_id uuid) OWNER TO postgres;

--
-- Name: commercial_launch_free_until(uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.commercial_launch_free_until(p_owner_id uuid) RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select case
    when public.commercial_launch_free_start(p_owner_id) is null then null
    else ((public.commercial_launch_free_start(p_owner_id)
             at time zone 'Europe/Istanbul') + interval '1 month')
           at time zone 'Europe/Istanbul'
  end;
$$;


ALTER FUNCTION public.commercial_launch_free_until(p_owner_id uuid) OWNER TO postgres;

--
-- Name: commercial_launch_price_until(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.commercial_launch_price_until() RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select public.app_config_timestamptz('commercial_launch_price_until', null);
$$;


ALTER FUNCTION public.commercial_launch_price_until() OWNER TO postgres;

--
-- Name: commercial_launch_start(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.commercial_launch_start() RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select public.app_config_timestamptz('commercial_launch_start', null);
$$;


ALTER FUNCTION public.commercial_launch_start() OWNER TO postgres;

--
-- Name: enqueue_supplier_launch_reminders(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.enqueue_supplier_launch_reminders() RETURNS integer
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select 0;
$$;


ALTER FUNCTION public.enqueue_supplier_launch_reminders() OWNER TO postgres;

--
-- Name: individual_launch_free_until(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.individual_launch_free_until() RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select public.app_config_timestamptz('individual_launch_free_until', null);
$$;


ALTER FUNCTION public.individual_launch_free_until() OWNER TO postgres;

--
-- Name: is_commercial_launch_free_active(uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.is_commercial_launch_free_active(p_owner_id uuid) RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_start timestamptz := public.commercial_launch_free_start(p_owner_id);
  v_until timestamptz;
begin
  if v_start is null then return false; end if;
  if now() < v_start then return false; end if;
  v_until := public.commercial_launch_free_until(p_owner_id);
  return now() < v_until;
end;
$$;


ALTER FUNCTION public.is_commercial_launch_free_active(p_owner_id uuid) OWNER TO postgres;

--
-- Name: is_launch_promo_active(uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.is_launch_promo_active(p_owner_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select exists (
    select 1 from public.user_entitlements e
    where e.owner_id = p_owner_id
      and e.promo_status = 'active'
      and e.promo_expires_at > now()
  );
$$;


ALTER FUNCTION public.is_launch_promo_active(p_owner_id uuid) OWNER TO postgres;

--
-- Name: is_supplier_launch_free_active(uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.is_supplier_launch_free_active(p_owner_id uuid) RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_start timestamptz := public.supplier_launch_free_start();
  v_until timestamptz := public.supplier_launch_free_until();
begin
  if v_start is null or v_until is null then return false; end if;
  if now() < v_start then return false; end if;
  if now() >= v_until then return false; end if;
  return exists (
    select 1 from public.profiles p
    where p.id = p_owner_id and p.account_type = 'wholesaler'
  );
end;
$$;


ALTER FUNCTION public.is_supplier_launch_free_active(p_owner_id uuid) OWNER TO postgres;

--
-- Name: supplier_launch_free_start(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.supplier_launch_free_start() RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select public.app_config_timestamptz('supplier_launch_free_start', null);
$$;


ALTER FUNCTION public.supplier_launch_free_start() OWNER TO postgres;

--
-- Name: supplier_launch_free_until(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.supplier_launch_free_until() RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select public.app_config_timestamptz('supplier_launch_free_until', null);
$$;


ALTER FUNCTION public.supplier_launch_free_until() OWNER TO postgres;

--
-- PostgreSQL database dump complete
--

\unrestrict cKbYQM91mEvIgRrc0Toe27ch7czTbpTj9WanR293YbzvYgxSRSciEvxH4u9h3tC


-- (2) DEFAULT PRIVILEGES kaynakli yetkilerin temizligi (PUBLIC'e dokunulmaz) ---
revoke all on function public.commercial_launch_free_start(uuid) from anon, authenticated, service_role;
revoke all on function public.commercial_launch_free_until(uuid) from anon, authenticated, service_role;
revoke all on function public.commercial_launch_price_until() from anon, authenticated, service_role;
revoke all on function public.commercial_launch_start() from anon, authenticated, service_role;
revoke all on function public.enqueue_supplier_launch_reminders() from anon, authenticated, service_role;
revoke all on function public.individual_launch_free_until() from anon, authenticated, service_role;
revoke all on function public.is_commercial_launch_free_active(uuid) from anon, authenticated, service_role;
revoke all on function public.is_launch_promo_active(uuid) from anon, authenticated, service_role;
revoke all on function public.is_supplier_launch_free_active(uuid) from anon, authenticated, service_role;
revoke all on function public.supplier_launch_free_start() from anon, authenticated, service_role;
revoke all on function public.supplier_launch_free_until() from anon, authenticated, service_role;

-- (3) Yedekteki ACL kayitlari birebir ---------------------------------------
--
-- PostgreSQL database dump
--

\restrict UKvLLpOG5clByx8Lsdadd6Tvb4RYzPNSGLvMwlOxstz1E7bNg554TqpJCiG0lgG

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
-- Name: FUNCTION commercial_launch_free_start(p_owner_id uuid); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.commercial_launch_free_start(p_owner_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.commercial_launch_free_start(p_owner_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.commercial_launch_free_start(p_owner_id uuid) TO service_role;


--
-- Name: FUNCTION commercial_launch_free_until(p_owner_id uuid); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.commercial_launch_free_until(p_owner_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.commercial_launch_free_until(p_owner_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.commercial_launch_free_until(p_owner_id uuid) TO service_role;


--
-- Name: FUNCTION commercial_launch_price_until(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.commercial_launch_price_until() FROM PUBLIC;
GRANT ALL ON FUNCTION public.commercial_launch_price_until() TO authenticated;
GRANT ALL ON FUNCTION public.commercial_launch_price_until() TO service_role;


--
-- Name: FUNCTION commercial_launch_start(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.commercial_launch_start() FROM PUBLIC;
GRANT ALL ON FUNCTION public.commercial_launch_start() TO authenticated;
GRANT ALL ON FUNCTION public.commercial_launch_start() TO service_role;


--
-- Name: FUNCTION enqueue_supplier_launch_reminders(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.enqueue_supplier_launch_reminders() FROM PUBLIC;
GRANT ALL ON FUNCTION public.enqueue_supplier_launch_reminders() TO service_role;


--
-- Name: FUNCTION individual_launch_free_until(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.individual_launch_free_until() FROM PUBLIC;
GRANT ALL ON FUNCTION public.individual_launch_free_until() TO authenticated;
GRANT ALL ON FUNCTION public.individual_launch_free_until() TO service_role;


--
-- Name: FUNCTION is_commercial_launch_free_active(p_owner_id uuid); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.is_commercial_launch_free_active(p_owner_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_commercial_launch_free_active(p_owner_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_commercial_launch_free_active(p_owner_id uuid) TO service_role;


--
-- Name: FUNCTION is_launch_promo_active(p_owner_id uuid); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.is_launch_promo_active(p_owner_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_launch_promo_active(p_owner_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_launch_promo_active(p_owner_id uuid) TO service_role;


--
-- Name: FUNCTION is_supplier_launch_free_active(p_owner_id uuid); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.is_supplier_launch_free_active(p_owner_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_supplier_launch_free_active(p_owner_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_supplier_launch_free_active(p_owner_id uuid) TO service_role;


--
-- Name: FUNCTION supplier_launch_free_start(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.supplier_launch_free_start() FROM PUBLIC;
GRANT ALL ON FUNCTION public.supplier_launch_free_start() TO authenticated;
GRANT ALL ON FUNCTION public.supplier_launch_free_start() TO service_role;


--
-- Name: FUNCTION supplier_launch_free_until(); Type: ACL; Schema: public; Owner: postgres
--

REVOKE ALL ON FUNCTION public.supplier_launch_free_until() FROM PUBLIC;
GRANT ALL ON FUNCTION public.supplier_launch_free_until() TO authenticated;
GRANT ALL ON FUNCTION public.supplier_launch_free_until() TO service_role;


--
-- PostgreSQL database dump complete
--

\unrestrict UKvLLpOG5clByx8Lsdadd6Tvb4RYzPNSGLvMwlOxstz1E7bNg554TqpJCiG0lgG


-- (4) Ayarlar (deger + updated_at yedekteki gibi) --------------------------
insert into public.app_runtime_config (key, value, updated_at) values ('commercial_launch_start', $p5v$"2026-09-28T00:00:00+03:00"$p5v$::jsonb, '2026-09-27 21:33:06.89108+00'::timestamptz);
insert into public.app_runtime_config (key, value, updated_at) values ('commercial_launch_price_until', $p5v$"2027-10-01T00:00:00+03:00"$p5v$::jsonb, '2026-09-25 14:50:03.860524+00'::timestamptz);
insert into public.app_runtime_config (key, value, updated_at) values ('individual_launch_free_until', $p5v$"2027-10-01T00:00:00+03:00"$p5v$::jsonb, '2026-09-27 08:21:53.950333+00'::timestamptz);
insert into public.app_runtime_config (key, value, updated_at) values ('supplier_launch_free_start', $p5v$"2026-09-25T00:00:00+03:00"$p5v$::jsonb, '2026-09-25 08:58:34.60297+00'::timestamptz);
insert into public.app_runtime_config (key, value, updated_at) values ('supplier_launch_free_until', $p5v$"2027-10-01T00:00:00+03:00"$p5v$::jsonb, '2026-09-25 08:58:20.216849+00'::timestamptz);
insert into public.app_runtime_config (key, value, updated_at) values ('supplier_paid_packages_published', $p5v$false$p5v$::jsonb, '2026-09-25 08:58:20.216849+00'::timestamptz);

-- (6) Son kontrol: baslangic envanteriyle birebir (fark -> RAISE -> tum islem geri alinir) --
set client_min_messages = notice;
select pg_catalog.set_config('search_path', '', true), pg_catalog.set_config('timezone', 'UTC', true);
create temp table p5_exp (x text not null) on commit drop;
insert into p5_exp (x) values
  ('cfg|commercial_launch_price_until|"2027-10-01T00:00:00+03:00"|2026-09-25 14:50:03.860524+00'),
  ('cfg|commercial_launch_start|"2026-09-28T00:00:00+03:00"|2026-09-27 21:33:06.89108+00'),
  ('cfg|individual_launch_free_until|"2027-10-01T00:00:00+03:00"|2026-09-27 08:21:53.950333+00'),
  ('cfg|supplier_launch_free_start|"2026-09-25T00:00:00+03:00"|2026-09-25 08:58:34.60297+00'),
  ('cfg|supplier_launch_free_until|"2027-10-01T00:00:00+03:00"|2026-09-25 08:58:20.216849+00'),
  ('cfg|supplier_paid_packages_published|false|2026-09-25 08:58:20.216849+00'),
  ('fnx|public.commercial_launch_free_start(uuid)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_free_start(uuid)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_free_start(uuid)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_free_until(uuid)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_free_until(uuid)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_free_until(uuid)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_price_until()|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_price_until()|postgres|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_price_until()|service_role|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_start()|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_start()|postgres|EXECUTE|postgres|false'),
  ('fnx|public.commercial_launch_start()|service_role|EXECUTE|postgres|false'),
  ('fnx|public.enqueue_supplier_launch_reminders()|postgres|EXECUTE|postgres|false'),
  ('fnx|public.enqueue_supplier_launch_reminders()|service_role|EXECUTE|postgres|false'),
  ('fnx|public.individual_launch_free_until()|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.individual_launch_free_until()|postgres|EXECUTE|postgres|false'),
  ('fnx|public.individual_launch_free_until()|service_role|EXECUTE|postgres|false'),
  ('fnx|public.is_commercial_launch_free_active(uuid)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.is_commercial_launch_free_active(uuid)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.is_commercial_launch_free_active(uuid)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.is_launch_promo_active(uuid)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.is_launch_promo_active(uuid)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.is_launch_promo_active(uuid)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.is_supplier_launch_free_active(uuid)|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.is_supplier_launch_free_active(uuid)|postgres|EXECUTE|postgres|false'),
  ('fnx|public.is_supplier_launch_free_active(uuid)|service_role|EXECUTE|postgres|false'),
  ('fnx|public.supplier_launch_free_start()|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.supplier_launch_free_start()|postgres|EXECUTE|postgres|false'),
  ('fnx|public.supplier_launch_free_start()|service_role|EXECUTE|postgres|false'),
  ('fnx|public.supplier_launch_free_until()|authenticated|EXECUTE|postgres|false'),
  ('fnx|public.supplier_launch_free_until()|postgres|EXECUTE|postgres|false'),
  ('fnx|public.supplier_launch_free_until()|service_role|EXECUTE|postgres|false'),
  ('own|fn|public.commercial_launch_free_start(uuid)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.commercial_launch_free_until(uuid)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.commercial_launch_price_until()|postgres|secdef=true|search_path=""'),
  ('own|fn|public.commercial_launch_start()|postgres|secdef=true|search_path=""'),
  ('own|fn|public.enqueue_supplier_launch_reminders()|postgres|secdef=true|search_path=""'),
  ('own|fn|public.individual_launch_free_until()|postgres|secdef=true|search_path=""'),
  ('own|fn|public.is_commercial_launch_free_active(uuid)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.is_launch_promo_active(uuid)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.is_supplier_launch_free_active(uuid)|postgres|secdef=true|search_path=""'),
  ('own|fn|public.supplier_launch_free_start()|postgres|secdef=true|search_path=""'),
  ('own|fn|public.supplier_launch_free_until()|postgres|secdef=true|search_path=""');
create temp table p5_cur on commit drop as
select x from (
  select 'fnx|' || p.oid::regprocedure::text || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text as x
    from pg_proc p cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
    where p.pronamespace = 'public'::regnamespace and p.proname in ('is_commercial_launch_free_active', 'commercial_launch_free_until', 'commercial_launch_free_start', 'commercial_launch_price_until', 'commercial_launch_start', 'is_supplier_launch_free_active', 'supplier_launch_free_until', 'supplier_launch_free_start', 'individual_launch_free_until', 'is_launch_promo_active', 'enqueue_supplier_launch_reminders')
  union all
  select 'own|fn|' || p.oid::regprocedure::text || '|' || pg_get_userbyid(p.proowner) || '|secdef=' || p.prosecdef::text || '|' || coalesce(array_to_string(p.proconfig, ';'), '')
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('is_commercial_launch_free_active', 'commercial_launch_free_until', 'commercial_launch_free_start', 'commercial_launch_price_until', 'commercial_launch_start', 'is_supplier_launch_free_active', 'supplier_launch_free_until', 'supplier_launch_free_start', 'individual_launch_free_until', 'is_launch_promo_active', 'enqueue_supplier_launch_reminders')
  union all
  select 'tbl|' || c.oid::regclass::text || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text
    from pg_class c cross join lateral aclexplode(coalesce(c.relacl, acldefault('r'::"char", c.relowner))) a
    where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and c.relname in ('')
  union all
  select 'own|rel|' || c.oid::regclass::text || '|' || pg_get_userbyid(c.relowner) || '|rls=' || c.relrowsecurity::text || '|force=' || c.relforcerowsecurity::text
    from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and c.relname in ('')
  union all
  select 'colacl|' || c.oid::regclass::text || '.' || t.attname || '|' || case when a.grantee = 0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end
         || '|' || a.privilege_type || '|' || pg_get_userbyid(a.grantor) || '|' || a.is_grantable::text
    from pg_attribute t join pg_class c on c.oid = t.attrelid cross join lateral aclexplode(t.attacl) a
    where c.relnamespace = 'public'::regnamespace and t.attacl is not null and c.relname in ('')
  union all
  select 'cfg|' || key || '|' || value::text || '|' || updated_at::text from public.app_runtime_config where key in ('commercial_launch_start', 'commercial_launch_price_until', 'individual_launch_free_until', 'supplier_launch_free_start', 'supplier_launch_free_until', 'supplier_paid_packages_published')
) s;
do $p5chk$
declare v_miss text; v_extra text; n_fn int; n_tbl int;
begin
  select count(*) into n_fn from pg_catalog.pg_proc where pronamespace = 'public'::regnamespace and proname in ('is_commercial_launch_free_active', 'commercial_launch_free_until', 'commercial_launch_free_start', 'commercial_launch_price_until', 'commercial_launch_start', 'is_supplier_launch_free_active', 'supplier_launch_free_until', 'supplier_launch_free_start', 'individual_launch_free_until', 'is_launch_promo_active', 'enqueue_supplier_launch_reminders');
  select count(*) into n_tbl from pg_catalog.pg_class where relnamespace = 'public'::regnamespace and relkind in ('r', 'p') and relname in ('');
  if n_fn <> 11 or n_tbl <> 0 then
    raise exception '5B rollback son kontrol: fonksiyon %/11, tablo %/0', n_fn, n_tbl;
  end if;
  select string_agg(x, ' ; ' order by x) into v_miss from (select x from pg_temp.p5_exp except select x from pg_temp.p5_cur) z;
  select string_agg(x, ' ; ' order by x) into v_extra from (select x from pg_temp.p5_cur except select x from pg_temp.p5_exp) z;
  if v_miss is not null or v_extra is not null then
    raise exception '5B rollback son kontrol: yetki/sahiplik/ayar farki. eksik=[%] fazla=[%]', coalesce(v_miss, ''), coalesce(v_extra, '');
  end if;
  raise notice '5B rollback son kontrol GECTI: % satir birebir (EXECUTE, tablo, kolon, PUBLIC, sahiplik, ayar)', (select count(*) from pg_temp.p5_exp);
end
$p5chk$;

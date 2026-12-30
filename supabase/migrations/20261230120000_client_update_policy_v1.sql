-- 20261230120000_client_update_policy_v1: istemci guncelleme politikasi (YALNIZ EKLEME).
-- Geri donus: supabase/rollbacks/20261230120000_client_update_policy_v1_down.sql
-- Duman testi: supabase/tests/client_update_policy/smoke_rollback.sql (geri alinan islem)
--
-- 1.2.0+4 ve sonrasi acilista bu RPC'yi sorar; RPC yoksa / hata verirse istemci 'ok' kabul eder
-- (fail-open). Eski surumler (<= 1.1.0+3) bu RPC'yi hic cagirmaz -> davranislari DEGISMEZ.
--
-- V1 VARSAYILANI: herkese 'ok'. Bu migration HICBIR ayar anahtari eklemez.
-- Zorunlu guncelleme CIFT KILITLI: 'required' yalniz su UC kosul birlikteyse doner:
--   client_required_enabled = true   (bu anahtar ayrica, kullanici onayiyla eklenir)
--   client_min_build_<platform> > p_build
--   client_required_after yoksa ya da gecmisse
-- Aksi halde min/recommended esigi asilmissa en fazla 'recommended'.
-- Istemci 'required'da bile "Simdilik devam et" sunar: kullanici kilitlenmez.
-- app_runtime_config istemciye KAPALI kalir; yalniz bu 3 alan (status/store_url/message) doner.

create or replace function public.client_update_policy(p_platform text, p_build integer)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_min int;
  v_rec int;
  v_required_enabled boolean;
  v_required_after timestamptz;
  v_url text;
  v_msg text;
  v_status text := 'ok';
begin
  if p_platform is null or p_platform not in ('android', 'ios') or p_build is null or p_build < 0 then
    return jsonb_build_object('status', 'ok');
  end if;

  select
    max(case when key = 'client_min_build_' || p_platform then (value #>> '{}')::int end),
    max(case when key = 'client_recommended_build_' || p_platform then (value #>> '{}')::int end),
    bool_or(case when key = 'client_required_enabled' then (value #>> '{}')::boolean end),
    max(case when key = 'client_required_after' then (value #>> '{}')::timestamptz end),
    max(case when key = 'client_store_url_' || p_platform then value #>> '{}' end),
    max(case when key = 'client_update_message' then value #>> '{}' end)
  into v_min, v_rec, v_required_enabled, v_required_after, v_url, v_msg
  from public.app_runtime_config
  where key in ('client_min_build_' || p_platform, 'client_recommended_build_' || p_platform,
                'client_required_enabled', 'client_required_after',
                'client_store_url_' || p_platform, 'client_update_message');

  if coalesce(v_min, 0) > p_build then
    if coalesce(v_required_enabled, false)
       and (v_required_after is null or now() >= v_required_after) then
      v_status := 'required';
    else
      v_status := 'recommended';
    end if;
  elsif coalesce(v_rec, 0) > p_build then
    v_status := 'recommended';
  end if;

  if v_status = 'ok' then
    return jsonb_build_object('status', 'ok');
  end if;
  return jsonb_build_object(
    'status', v_status,
    'store_url', case when v_url like 'https://%' then v_url end,
    'message', v_msg
  );
exception when others then
  -- Bozuk ayar degeri (ornegin sayi olmayan build) kullaniciyi etkilemez.
  return jsonb_build_object('status', 'ok');
end;
$$;

revoke all on function public.client_update_policy(text, integer) from public;
grant execute on function public.client_update_policy(text, integer) to anon, authenticated, service_role;

-- Guard: V1'de hicbir istemciye ok disinda bir sey donmemeli; app_runtime_config kapali kalmali.
do $$
declare
  b int;
begin
  for b in 1..10 loop
    if public.client_update_policy('android', b) ->> 'status' <> 'ok'
       or public.client_update_policy('ios', b) ->> 'status' <> 'ok' then
      raise exception 'p5_01 durdu: V1 varsayilani ok degil (build %)', b;
    end if;
  end loop;
  if has_table_privilege('anon', 'public.app_runtime_config', 'SELECT')
     or has_table_privilege('authenticated', 'public.app_runtime_config', 'SELECT') then
    raise exception 'p5_01 durdu: app_runtime_config istemciye acik';
  end if;
end
$$;

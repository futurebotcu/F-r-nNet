-- client_update_policy — GERI ALINAN duman testi. Migration 20261230120000 uygulandiktan sonra calistirilir.
-- Ayar anahtarlari yalniz bu islemde eklenir; sonda RAISE ile hepsi geri alinir.
do $smoke$
declare
  r text[] := '{}';
  v jsonb;
begin
  v := public.client_update_policy('android', 4);
  r := r || (case when v ->> 'status' = 'ok' then 'U01 varsayilan ok: OK' else 'U01 FAIL ' || v::text end);
  v := public.client_update_policy('web', 1);
  r := r || (case when v ->> 'status' = 'ok' then 'U02 bilinmeyen platform ok: OK' else 'U02 FAIL' end);
  v := public.client_update_policy('android', null);
  r := r || (case when v ->> 'status' = 'ok' then 'U03 null build ok: OK' else 'U03 FAIL' end);

  insert into public.app_runtime_config (key, value) values
    ('client_recommended_build_android', '5'::jsonb),
    ('client_store_url_android', to_jsonb('https://play.google.com/store/apps/details?id=com.firinnet.firin_defter'::text));
  v := public.client_update_policy('android', 4);
  r := r || (case when v ->> 'status' = 'recommended' and v ->> 'store_url' like 'https://%'
    then 'U04 recommended + https url: OK' else 'U04 FAIL ' || v::text end);
  v := public.client_update_policy('android', 5);
  r := r || (case when v ->> 'status' = 'ok' then 'U05 guncel surum ok: OK' else 'U05 FAIL' end);

  -- min esigi asildi ama zorunluluk ACIK DEGIL -> yalniz recommended (cift kilit)
  insert into public.app_runtime_config (key, value) values ('client_min_build_android', '4'::jsonb);
  v := public.client_update_policy('android', 3);
  r := r || (case when v ->> 'status' = 'recommended'
    then 'U06 enabled olmadan required YOK: OK' else 'U06 FAIL ' || v::text end);

  insert into public.app_runtime_config (key, value) values
    ('client_required_enabled', 'true'::jsonb),
    ('client_required_after', to_jsonb((now() + interval '7 days')::text));
  v := public.client_update_policy('android', 3);
  r := r || (case when v ->> 'status' = 'recommended'
    then 'U07 required_after gelecekte -> recommended: OK' else 'U07 FAIL ' || v::text end);
  update public.app_runtime_config set value = to_jsonb((now() - interval '1 minute')::text)
    where key = 'client_required_after';
  v := public.client_update_policy('android', 3);
  r := r || (case when v ->> 'status' = 'required' then 'U08 tum kosullar -> required: OK' else 'U08 FAIL ' || v::text end);
  v := public.client_update_policy('ios', 3);
  r := r || (case when v ->> 'status' = 'ok' then 'U09 platformlar bagimsiz: OK' else 'U09 FAIL ' || v::text end);

  update public.app_runtime_config set value = to_jsonb('javascript:alert(1)'::text)
    where key = 'client_store_url_android';
  v := public.client_update_policy('android', 3);
  r := r || (case when v ->> 'store_url' is null then 'U10 https olmayan url donmez: OK' else 'U10 FAIL' end);
  update public.app_runtime_config set value = to_jsonb('dort'::text) where key = 'client_min_build_android';
  v := public.client_update_policy('android', 3);
  r := r || (case when v ->> 'status' = 'ok' then 'U11 bozuk ayar -> ok: OK' else 'U11 FAIL ' || v::text end);

  r := r || (case when has_function_privilege('anon', 'public.client_update_policy(text, integer)', 'execute')
    then 'U12 anon cagirabilir: OK' else 'U12 FAIL' end);
  r := r || (case when not has_table_privilege('anon', 'public.app_runtime_config', 'SELECT')
    then 'U13 app_runtime_config anon''a kapali: OK' else 'U13 FAIL' end);

  raise exception 'SMOKE_RESULTS%', E'\n' || array_to_string(r, E'\n');
end
$smoke$;

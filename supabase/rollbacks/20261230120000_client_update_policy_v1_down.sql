-- GERI DONUS: 20261230120000_client_update_policy_v1 oncesine. Istemci RPC yoksa 'ok' kabul eder (fail-open);
-- bu yuzden geri donus hicbir surumu etkilemez. Eklenmis olabilecek client_* anahtarlari da silinir.
drop function if exists public.client_update_policy(text, integer);
delete from public.app_runtime_config
  where key in ('client_min_build_android', 'client_min_build_ios',
                'client_recommended_build_android', 'client_recommended_build_ios',
                'client_required_enabled', 'client_required_after',
                'client_store_url_android', 'client_store_url_ios', 'client_update_message');

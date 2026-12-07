-- The event trigger remains installed; only direct API/RPC execution is revoked.
revoke all on function public.rls_auto_enable() from public, anon, authenticated;

-- The auth trigger invokes this function as owner; API clients must not call it directly.
revoke execute on function public.handle_new_user() from public, anon, authenticated;

-- Only the recipient of a pending friend request may accept or decline it.
drop policy if exists "Participants update friendship" on public.friendships;
revoke update on public.friendships from authenticated;
grant update(status) on public.friendships to authenticated;
create policy "Recipient accepts or declines pending request"
on public.friendships for update to authenticated
using ((select auth.uid()) = addressee_id and status = 'pending')
with check ((select auth.uid()) = addressee_id and status in ('accepted','declined'));

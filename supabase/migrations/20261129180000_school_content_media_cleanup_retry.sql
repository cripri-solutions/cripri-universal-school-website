-- Forward-only addition for the already-existing CRIPRI Recovery Bin.
-- The recovery tables and RPC predate this migration in the live project.
-- This migration adds retryable Storage cleanup without recreating that schema.

begin;

do $$
begin
  if to_regclass('public.school_content_items') is null
     or to_regclass('public.school_content_item_audit') is null
     or to_regclass('public.school_memberships') is null then
    raise exception 'Expected CRIPRI school content and membership tables are missing';
  end if;
  if not exists (
    select 1 from information_schema.columns
    where table_schema='public'
      and table_name='school_content_item_audit'
      and column_name='media_path'
  ) then
    raise exception 'Expected media_path audit column is missing; reconcile the existing recovery schema first';
  end if;
end $$;

alter table public.school_content_item_audit
  add column if not exists media_cleanup_status text not null default 'not_required'
  check (media_cleanup_status in ('not_required','pending','completed'));

-- Preserve any older permanent-deletion entries that still have an attached file path.
update public.school_content_item_audit
set media_cleanup_status='pending'
where action='PERMANENTLY_DELETED'
  and media_path is not null
  and media_cleanup_status='not_required';

drop policy if exists "school admins read school content item audit"
  on public.school_content_item_audit;
create policy "school admins read school content item audit"
on public.school_content_item_audit
for select to authenticated
using (
  exists (
    select 1
    from public.school_memberships m
    join public.schools s on s.id=m.school_id
    where m.school_id=school_content_item_audit.school_id
      and m.user_id=(select auth.uid())
      and m.role in ('school_admin','institution_admin')
      and s.status='active'
  )
);

revoke insert,update,delete on public.school_content_item_audit from anon,authenticated;
grant select on public.school_content_item_audit to authenticated;

create or replace function public.mark_school_media_cleanup_complete(p_audit_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_school_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Authentication required' using errcode='28000';
  end if;

  select a.school_id into v_school_id
  from public.school_content_item_audit a
  join public.schools s on s.id=a.school_id
  where a.id=p_audit_id
    and a.action='PERMANENTLY_DELETED'
    and a.media_path is not null
    and a.media_cleanup_status='pending'
    and s.status='active'
    and exists (
      select 1 from public.school_memberships m
      where m.school_id=a.school_id
        and m.user_id=auth.uid()
        and m.role in ('school_admin','institution_admin')
    )
  for update of a;

  if not found then
    raise exception 'Pending cleanup record not found or administrator access denied'
      using errcode='42501';
  end if;

  update public.school_content_item_audit
  set media_cleanup_status='completed'
  where id=p_audit_id;

  return jsonb_build_object('audit_id',p_audit_id,'media_cleanup_status','completed');
end;
$function$;

revoke all on function public.mark_school_media_cleanup_complete(uuid) from public,anon;
grant execute on function public.mark_school_media_cleanup_complete(uuid) to authenticated;

-- New permanent deletions enter the pending queue when they have media.
create or replace function public.manage_school_content_item(
  p_content_id uuid,
  p_action text,
  p_confirm_permanent_delete boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_actor uuid:=auth.uid();
  v_item public.school_content_items%rowtype;
  v_next_status text;
  v_audit_action text;
begin
  if v_actor is null then
    raise exception 'Authentication required' using errcode='28000';
  end if;

  if p_action is null or p_action not in ('recover','restore','permanent_delete') then
    raise exception 'Unsupported content action' using errcode='22023';
  end if;

  select ci.* into v_item
  from public.school_content_items ci
  join public.schools s on s.id=ci.school_id
  join public.school_memberships m on m.school_id=ci.school_id
  where ci.id=p_content_id
    and m.user_id=v_actor
    and m.role in ('school_admin','institution_admin')
    and s.status='active'
  for update of ci;

  if not found then
    raise exception 'Content not found or administrator access denied' using errcode='42501';
  end if;

  if p_action='recover' then
    if v_item.status='recovery' then
      raise exception 'This item is already in the Recovery Bin' using errcode='22023';
    end if;
    v_next_status:='recovery';
    v_audit_action:='MOVED_TO_RECOVERY';

  elsif p_action='restore' then
    if v_item.status<>'recovery' then
      raise exception 'Only items in the Recovery Bin can be restored' using errcode='22023';
    end if;
    v_next_status:='draft';
    v_audit_action:='RESTORED_AS_DRAFT';

  else
    if v_item.status<>'recovery' or p_confirm_permanent_delete is not true then
      raise exception 'Permanent deletion requires Recovery Bin status and explicit confirmation' using errcode='22023';
    end if;

    insert into public.school_content_item_audit
      (school_id,content_id,actor_user_id,action,content_title,previous_status,new_status,media_path,media_cleanup_status)
    values
      (v_item.school_id,v_item.id,v_actor,'PERMANENTLY_DELETED',
       v_item.title,'recovery','permanently_deleted',v_item.media_path,
       case when v_item.media_path is null then 'not_required' else 'pending' end);

    delete from public.school_content_items where id=v_item.id;
    return jsonb_build_object('content_id',v_item.id,'status','permanently_deleted');
  end if;

  update public.school_content_items
  set status=v_next_status,
      publish_at=case when v_next_status='recovery' then null else publish_at end,
      updated_by=v_actor,
      updated_at=now()
  where id=v_item.id;

  insert into public.school_content_item_audit
    (school_id,content_id,actor_user_id,action,content_title,previous_status,new_status)
  values
    (v_item.school_id,v_item.id,v_actor,v_audit_action,v_item.title,v_item.status,v_next_status);

  return jsonb_build_object('content_id',v_item.id,'status',v_next_status);
end;
$function$;

revoke all on function public.manage_school_content_item(uuid,text,boolean) from public,anon;
grant execute on function public.manage_school_content_item(uuid,text,boolean) to authenticated;

commit;

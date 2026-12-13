-- Automatically connect parent accounts to students when the student record
-- already contains the exact parent/guardian name. Ambiguous duplicate parent
-- names are deliberately skipped to avoid exposing a child's record to the
-- wrong account. The explicit admin link remains available for those cases.

create or replace function public.auto_link_parent_student_by_name()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_parent_id uuid;
  v_student_id uuid;
  v_parent_name text;
begin
  if TG_TABLE_NAME = 'profiles' then
    if NEW.role <> 'parent' or coalesce(trim(NEW.full_name), '') = '' then
      return NEW;
    end if;
    v_parent_name := lower(trim(NEW.full_name));

    -- Only link if this parent name identifies exactly one parent account.
    if (select count(*) from public.profiles p
        where p.role = 'parent' and lower(trim(p.full_name)) = v_parent_name) <> 1 then
      return NEW;
    end if;

    insert into public.parent_students(parent_id, student_id)
    select NEW.id, s.id
    from public.students s
    where coalesce(trim(s.parent_name), '') <> ''
      and lower(trim(s.parent_name)) = v_parent_name
    on conflict (parent_id, student_id) do nothing;

    return NEW;
  end if;

  if TG_TABLE_NAME = 'students' then
    if coalesce(trim(NEW.parent_name), '') = '' then
      return NEW;
    end if;
    v_parent_name := lower(trim(NEW.parent_name));

    -- Do not guess if multiple parent accounts share the same full name.
    select p.id into v_parent_id
    from public.profiles p
    where p.role = 'parent'
      and lower(trim(p.full_name)) = v_parent_name
    order by p.created_at
    limit 1;

    if v_parent_id is not null and
       (select count(*) from public.profiles p
        where p.role = 'parent' and lower(trim(p.full_name)) = v_parent_name) = 1 then
      insert into public.parent_students(parent_id, student_id)
      values (v_parent_id, NEW.id)
      on conflict (parent_id, student_id) do nothing;
    end if;
    return NEW;
  end if;

  return NEW;
end;
$$;

drop trigger if exists auto_link_parent_profile_to_students on public.profiles;
create trigger auto_link_parent_profile_to_students
after insert or update of role, full_name on public.profiles
for each row execute function public.auto_link_parent_student_by_name();

drop trigger if exists auto_link_student_to_parent_profile on public.students;
create trigger auto_link_student_to_parent_profile
after insert or update of parent_name on public.students
for each row execute function public.auto_link_parent_student_by_name();

-- Backfill existing records with exact, unique parent-name matches.
insert into public.parent_students(parent_id, student_id)
select p.id, s.id
from public.profiles p
join public.students s
  on lower(trim(p.full_name)) = lower(trim(s.parent_name))
where p.role = 'parent'
  and coalesce(trim(p.full_name), '') <> ''
  and coalesce(trim(s.parent_name), '') <> ''
  and (
    select count(*)
    from public.profiles p2
    where p2.role = 'parent'
      and lower(trim(p2.full_name)) = lower(trim(p.full_name))
  ) = 1
on conflict (parent_id, student_id) do nothing;

grant select on public.parent_students, public.students to authenticated;
notify pgrst, 'reload schema';

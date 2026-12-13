-- Link existing student records to their registered class using Grade + Section.
-- Only update rows where exactly one class matches; do not guess ambiguous assignments.
grant select on table public.students to authenticated;
drop policy if exists "staff read all students" on public.students;
create policy "staff read all students"
on public.students for select to authenticated
using (public.current_user_role() in ('admin','teacher'));

update public.students s
set class_id = c.id
from public.classes c
where s.class_id is null
  and nullif(trim(s.grade),'') is not null
  and nullif(trim(s.section),'') is not null
  and lower(regexp_replace(trim(s.grade), '^grade\\s*', '', 'i')) =
      lower(regexp_replace(trim(c.grade), '^grade\\s*', '', 'i'))
  and lower(trim(s.section)) = lower(trim(c.section))
  and (
    select count(*) from public.classes c2
    where lower(regexp_replace(trim(c2.grade), '^grade\\s*', '', 'i')) =
          lower(regexp_replace(trim(s.grade), '^grade\\s*', '', 'i'))
      and lower(trim(c2.section)) = lower(trim(s.section))
  ) = 1;

notify pgrst, 'reload schema';

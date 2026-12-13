-- Ensure parents can read the basic profile of each student linked to their own account.
-- Existing admin/teacher access remains unchanged; parents see only linked children.
grant select on public.parent_students, public.students to authenticated;

drop policy if exists "parents read linked student profiles" on public.students;
create policy "parents read linked student profiles"
on public.students
for select
to authenticated
using (
  exists (
    select 1
    from public.parent_students ps
    where ps.student_id = students.id
      and ps.parent_id = auth.uid()
  )
);

drop policy if exists "parents read their own child links" on public.parent_students;
create policy "parents read their own child links"
on public.parent_students
for select
to authenticated
using (
  parent_id = auth.uid()
  or public.current_user_role() = 'admin'
);

notify pgrst, 'reload schema';

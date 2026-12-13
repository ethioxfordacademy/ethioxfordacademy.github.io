-- Add an administrator-controlled result release workflow.
alter table public.exam_results
  add column if not exists is_published boolean not null default false;

drop policy if exists "results scoped read" on public.exam_results;
create policy "results scoped read" on public.exam_results
for select to authenticated
using (
  public.current_user_role() in ('admin','teacher')
  or (
    is_published = true
    and exists (
      select 1 from public.students s
      where s.id = exam_results.student_id
        and (
          s.profile_id = auth.uid()
          or exists (select 1 from public.parent_students ps where ps.student_id=s.id and ps.parent_id=auth.uid())
        )
    )
  )
);

drop policy if exists "teacher manage assigned results" on public.exam_results;
create policy "teacher manage assigned results" on public.exam_results
for all to authenticated
using (
  public.current_user_role() = 'admin'
  or (public.current_user_role() = 'teacher' and is_published = false
    and exists (select 1 from public.exams e join public.students s on s.id=exam_results.student_id
      where e.id=exam_results.exam_id and e.class_id=s.class_id
      and public.teacher_is_assigned_to_class(e.class_id)))
)
with check (
  public.current_user_role() = 'admin'
  or (public.current_user_role() = 'teacher' and is_published = false
    and exists (select 1 from public.exams e join public.students s on s.id=exam_results.student_id
      where e.id=exam_results.exam_id and e.class_id=s.class_id
      and public.teacher_is_assigned_to_class(e.class_id)))
);

notify pgrst, 'reload schema';

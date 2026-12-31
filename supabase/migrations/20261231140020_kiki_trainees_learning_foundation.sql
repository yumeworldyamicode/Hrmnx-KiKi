-- KiKi Trainees learning foundation
-- Applied to the KiKi Supabase project as migration 20261231140020.
-- Trainee access is provisioned by programme staff; a KiKi account alone is not an enrolment.

insert into public.permissions (name, slug, description, module)
values ('Manage KiKi Trainees','trainees.manage',
        'Manage KiKi Trainees courses, lessons, exercises, enrollments and evaluations.',
        'KiKi Trainees')
on conflict (slug) do nothing;

create table if not exists public.kiki_trainee_enrollments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','active','paused','completed','withdrawn')),
  cohort_name text,
  training_level text not null default 'foundation' check (training_level in ('foundation','developing','advanced')),
  enrolled_at timestamptz not null default now(),
  activated_at timestamptz,
  completed_at timestamptz,
  internal_notes text,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.kiki_training_courses (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  description text not null default '',
  category text not null check (category in ('vocal','dance','rap_diction','performance')),
  level text not null default 'foundation' check (level in ('foundation','developing','advanced')),
  estimated_minutes integer not null default 0 check (estimated_minutes >= 0),
  sort_order integer not null default 0,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  cover_image_url text,
  created_by uuid references public.profiles(id) on delete set null,
  updated_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.kiki_training_lessons (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.kiki_training_courses(id) on delete cascade,
  slug text not null,
  title text not null,
  summary text not null default '',
  lesson_type text not null default 'reading' check (lesson_type in ('reading','video','practice')),
  content_markdown text not null default '',
  video_url text,
  estimated_minutes integer not null default 10 check (estimated_minutes > 0),
  sort_order integer not null default 0,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  created_by uuid references public.profiles(id) on delete set null,
  updated_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(course_id, slug)
);

create table if not exists public.kiki_training_exercises (
  id uuid primary key default gen_random_uuid(),
  course_id uuid references public.kiki_training_courses(id) on delete set null,
  lesson_id uuid references public.kiki_training_lessons(id) on delete set null,
  title text not null,
  category text not null check (category in ('vocal','dance','rap_diction','performance','reflection')),
  instructions_markdown text not null default '',
  estimated_minutes integer not null default 5 check (estimated_minutes > 0 and estimated_minutes <= 60),
  sort_order integer not null default 0,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  safety_note text not null default 'Work at a comfortable pace, take breaks, and stop if anything feels uncomfortable.',
  created_by uuid references public.profiles(id) on delete set null,
  updated_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.kiki_trainee_course_assignments (
  id uuid primary key default gen_random_uuid(),
  enrollment_id uuid not null references public.kiki_trainee_enrollments(id) on delete cascade,
  course_id uuid not null references public.kiki_training_courses(id) on delete cascade,
  assigned_by uuid references public.profiles(id) on delete set null,
  assigned_at timestamptz not null default now(),
  due_at timestamptz,
  status text not null default 'assigned' check (status in ('assigned','in_progress','completed','cancelled')),
  unique(enrollment_id, course_id)
);

create table if not exists public.kiki_trainee_lesson_progress (
  id uuid primary key default gen_random_uuid(),
  enrollment_id uuid not null references public.kiki_trainee_enrollments(id) on delete cascade,
  lesson_id uuid not null references public.kiki_training_lessons(id) on delete cascade,
  status text not null default 'not_started' check (status in ('not_started','in_progress','completed')),
  started_at timestamptz,
  completed_at timestamptz,
  updated_at timestamptz not null default now(),
  unique(enrollment_id, lesson_id)
);

create table if not exists public.kiki_trainee_exercise_logs (
  id uuid primary key default gen_random_uuid(),
  enrollment_id uuid not null references public.kiki_trainee_enrollments(id) on delete cascade,
  exercise_id uuid not null references public.kiki_training_exercises(id) on delete cascade,
  practice_date date not null default current_date,
  duration_minutes integer check (duration_minutes is null or (duration_minutes > 0 and duration_minutes <= 60)),
  reflection text,
  completed_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.kiki_trainee_evaluations (
  id uuid primary key default gen_random_uuid(),
  enrollment_id uuid not null references public.kiki_trainee_enrollments(id) on delete cascade,
  evaluator_id uuid references public.profiles(id) on delete set null,
  period_start date not null,
  period_end date not null,
  status text not null default 'draft' check (status in ('draft','shared')),
  summary text not null default '',
  strengths text not null default '',
  focus_areas text not null default '',
  next_steps text not null default '',
  shared_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (period_end >= period_start)
);

create table if not exists public.kiki_trainee_evaluation_scores (
  id uuid primary key default gen_random_uuid(),
  evaluation_id uuid not null references public.kiki_trainee_evaluations(id) on delete cascade,
  skill_area text not null,
  feedback text not null default '',
  score smallint check (score is null or score between 1 and 5),
  sort_order integer not null default 0,
  unique(evaluation_id, skill_area)
);

create index if not exists kiki_trainee_enrollments_user_status_idx on public.kiki_trainee_enrollments(user_id,status);
create index if not exists kiki_training_courses_status_order_idx on public.kiki_training_courses(status,sort_order);
create index if not exists kiki_training_lessons_course_order_idx on public.kiki_training_lessons(course_id,status,sort_order);
create index if not exists kiki_training_exercises_category_order_idx on public.kiki_training_exercises(category,status,sort_order);
create index if not exists kiki_trainee_assignments_enrollment_idx on public.kiki_trainee_course_assignments(enrollment_id,status);
create index if not exists kiki_trainee_progress_enrollment_idx on public.kiki_trainee_lesson_progress(enrollment_id,status);
create index if not exists kiki_trainee_exercise_logs_enrollment_date_idx on public.kiki_trainee_exercise_logs(enrollment_id,practice_date desc);
create index if not exists kiki_trainee_evaluations_enrollment_period_idx on public.kiki_trainee_evaluations(enrollment_id,period_start desc);

alter table public.kiki_trainee_enrollments enable row level security;
alter table public.kiki_training_courses enable row level security;
alter table public.kiki_training_lessons enable row level security;
alter table public.kiki_training_exercises enable row level security;
alter table public.kiki_trainee_course_assignments enable row level security;
alter table public.kiki_trainee_lesson_progress enable row level security;
alter table public.kiki_trainee_exercise_logs enable row level security;
alter table public.kiki_trainee_evaluations enable row level security;
alter table public.kiki_trainee_evaluation_scores enable row level security;

grant select,insert,update,delete on public.kiki_trainee_enrollments to authenticated;
grant select,insert,update,delete on public.kiki_training_courses to authenticated;
grant select,insert,update,delete on public.kiki_training_lessons to authenticated;
grant select,insert,update,delete on public.kiki_training_exercises to authenticated;
grant select,insert,update,delete on public.kiki_trainee_course_assignments to authenticated;
grant select,insert,update,delete on public.kiki_trainee_lesson_progress to authenticated;
grant select,insert,update,delete on public.kiki_trainee_exercise_logs to authenticated;
grant select,insert,update,delete on public.kiki_trainee_evaluations to authenticated;
grant select,insert,update,delete on public.kiki_trainee_evaluation_scores to authenticated;

drop policy if exists "trainees read own enrollment" on public.kiki_trainee_enrollments;
create policy "trainees read own enrollment" on public.kiki_trainee_enrollments
for select to authenticated using (user_id=(select auth.uid()) or public.has_nemawashi_permission('trainees.manage'));
drop policy if exists "trainee managers manage enrollments" on public.kiki_trainee_enrollments;
create policy "trainee managers manage enrollments" on public.kiki_trainee_enrollments
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

drop policy if exists "active trainees read published courses" on public.kiki_training_courses;
create policy "active trainees read published courses" on public.kiki_training_courses
for select to authenticated using (
  (status='published' and exists(select 1 from public.kiki_trainee_enrollments e where e.user_id=(select auth.uid()) and e.status='active'))
  or public.has_nemawashi_permission('trainees.manage')
);
drop policy if exists "trainee managers manage courses" on public.kiki_training_courses;
create policy "trainee managers manage courses" on public.kiki_training_courses
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

drop policy if exists "active trainees read published lessons" on public.kiki_training_lessons;
create policy "active trainees read published lessons" on public.kiki_training_lessons
for select to authenticated using (
  (status='published'
   and exists(select 1 from public.kiki_training_courses c where c.id=course_id and c.status='published')
   and exists(select 1 from public.kiki_trainee_enrollments e where e.user_id=(select auth.uid()) and e.status='active'))
  or public.has_nemawashi_permission('trainees.manage')
);
drop policy if exists "trainee managers manage lessons" on public.kiki_training_lessons;
create policy "trainee managers manage lessons" on public.kiki_training_lessons
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

drop policy if exists "active trainees read published exercises" on public.kiki_training_exercises;
create policy "active trainees read published exercises" on public.kiki_training_exercises
for select to authenticated using (
  (status='published' and exists(select 1 from public.kiki_trainee_enrollments e where e.user_id=(select auth.uid()) and e.status='active'))
  or public.has_nemawashi_permission('trainees.manage')
);
drop policy if exists "trainee managers manage exercises" on public.kiki_training_exercises;
create policy "trainee managers manage exercises" on public.kiki_training_exercises
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

drop policy if exists "trainees read own course assignments" on public.kiki_trainee_course_assignments;
create policy "trainees read own course assignments" on public.kiki_trainee_course_assignments
for select to authenticated using (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()))
  or public.has_nemawashi_permission('trainees.manage')
);
drop policy if exists "trainee managers manage course assignments" on public.kiki_trainee_course_assignments;
create policy "trainee managers manage course assignments" on public.kiki_trainee_course_assignments
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

drop policy if exists "trainees read own lesson progress" on public.kiki_trainee_lesson_progress;
create policy "trainees read own lesson progress" on public.kiki_trainee_lesson_progress
for select to authenticated using (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()))
  or public.has_nemawashi_permission('trainees.manage')
);
drop policy if exists "trainees create own lesson progress" on public.kiki_trainee_lesson_progress;
create policy "trainees create own lesson progress" on public.kiki_trainee_lesson_progress
for insert to authenticated with check (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()) and e.status='active')
);
drop policy if exists "trainees update own lesson progress" on public.kiki_trainee_lesson_progress;
create policy "trainees update own lesson progress" on public.kiki_trainee_lesson_progress
for update to authenticated using (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()) and e.status='active')
) with check (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()) and e.status='active')
);
drop policy if exists "trainee managers manage lesson progress" on public.kiki_trainee_lesson_progress;
create policy "trainee managers manage lesson progress" on public.kiki_trainee_lesson_progress
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

drop policy if exists "trainees read own exercise logs" on public.kiki_trainee_exercise_logs;
create policy "trainees read own exercise logs" on public.kiki_trainee_exercise_logs
for select to authenticated using (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()))
  or public.has_nemawashi_permission('trainees.manage')
);
drop policy if exists "trainees create own exercise logs" on public.kiki_trainee_exercise_logs;
create policy "trainees create own exercise logs" on public.kiki_trainee_exercise_logs
for insert to authenticated with check (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()) and e.status='active')
);
drop policy if exists "trainees update own exercise logs" on public.kiki_trainee_exercise_logs;
create policy "trainees update own exercise logs" on public.kiki_trainee_exercise_logs
for update to authenticated using (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()) and e.status='active')
) with check (
  exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid()) and e.status='active')
);
drop policy if exists "trainee managers manage exercise logs" on public.kiki_trainee_exercise_logs;
create policy "trainee managers manage exercise logs" on public.kiki_trainee_exercise_logs
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

drop policy if exists "trainees read shared evaluations" on public.kiki_trainee_evaluations;
create policy "trainees read shared evaluations" on public.kiki_trainee_evaluations
for select to authenticated using (
  (status='shared' and exists(select 1 from public.kiki_trainee_enrollments e where e.id=enrollment_id and e.user_id=(select auth.uid())))
  or public.has_nemawashi_permission('trainees.manage')
);
drop policy if exists "trainee managers manage evaluations" on public.kiki_trainee_evaluations;
create policy "trainee managers manage evaluations" on public.kiki_trainee_evaluations
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

drop policy if exists "trainees read shared evaluation scores" on public.kiki_trainee_evaluation_scores;
create policy "trainees read shared evaluation scores" on public.kiki_trainee_evaluation_scores
for select to authenticated using (
  exists(select 1 from public.kiki_trainee_evaluations ev
         join public.kiki_trainee_enrollments e on e.id=ev.enrollment_id
         where ev.id=evaluation_id and ev.status='shared' and e.user_id=(select auth.uid()))
  or public.has_nemawashi_permission('trainees.manage')
);
drop policy if exists "trainee managers manage evaluation scores" on public.kiki_trainee_evaluation_scores;
create policy "trainee managers manage evaluation scores" on public.kiki_trainee_evaluation_scores
for all to authenticated using (public.has_nemawashi_permission('trainees.manage'))
with check (public.has_nemawashi_permission('trainees.manage'));

insert into public.kiki_training_courses (slug,title,description,category,level,estimated_minutes,sort_order,status)
values
('vocal-foundations','Vocal foundations','Build a comfortable foundation in vocal awareness, listening, pitch and musical expression.','vocal','foundation',45,1,'published'),
('dance-foundations','Dance foundations','Explore rhythm, coordination, movement vocabulary and choreography at a steady pace.','dance','foundation',45,2,'published'),
('rap-and-diction','Rap and diction','Develop clear articulation, rhythmic delivery, timing and expressive flow.','rap_diction','foundation',35,3,'published'),
('performance-foundations','Performance foundations','Explore expression, stage awareness, confidence and ensemble skills.','performance','foundation',35,4,'published')
on conflict (slug) do nothing;

insert into public.kiki_training_lessons
(course_id,slug,title,summary,lesson_type,content_markdown,estimated_minutes,sort_order,status)
select c.id,v.slug,v.title,v.summary,v.lesson_type,v.content_markdown,v.minutes,v.sort_order,'published'
from public.kiki_training_courses c
join (values
('vocal-foundations','getting-to-know-your-voice','Getting to know your voice','Notice comfort, tone and vocal habits without forcing your range.','reading',
$lesson$## Your voice is your instrument

Every voice is different. The goal is not to sound like another singer, but to understand your own voice and learn to use it comfortably.

### Notice, don't force
- Speak a short sentence at your natural volume.
- Notice where your voice feels relaxed and clear.
- Try a gentle hum only if it feels comfortable.
- Keep the volume easy; you do not need to reach high or low notes.

Keep water nearby, take breaks, and stop if your throat feels uncomfortable or your voice becomes strained. A qualified vocal teacher can help you develop technique that suits your voice.

**Reflection:** What did you notice about your natural speaking and singing voice?$lesson$,8,1),
('vocal-foundations','pitch-and-listening','Pitch and listening','Practise attentive listening and explore pitch at a comfortable level.','practice',
$lesson$## Listen first

Pitch practice begins with listening. Notice whether a sound moves higher, lower or stays in the same place.

1. Listen to a short, simple musical phrase.
2. Hum along softly only if it feels comfortable.
3. Pause and listen again.
4. Notice which parts were easy to follow.

There is no need to stretch for notes. Choose music that sits comfortably for your voice.

**Reflection:** Which part of the phrase was easiest to recognise?$lesson$,10,2),
('vocal-foundations','phrasing-and-expression','Phrasing and expression','Explore how a musical phrase can communicate an idea or feeling.','reading',
$lesson$## Make a phrase meaningful

Phrasing is how you shape a musical line so that it communicates clearly. Listen to a short song section and notice where the musical idea begins and ends, which words receive emphasis, and how the melody changes the character of the phrase.

Try describing the phrase in your own words before singing it. Keep the volume and range comfortable.

**Reflection:** What changed when you paid attention to the meaning of the phrase?$lesson$,12,3),
('dance-foundations','rhythm-and-counts','Rhythm and counts','Understand a steady beat and how counts help dancers move together.','reading',
$lesson$## Find the pulse

A steady beat helps dancers coordinate movement with music and one another. Listen to a song and tap a gentle pulse. Count along in groups of four if the music makes that easy. Notice when the music changes or pauses.

The aim is musical awareness, not speed. Choose a comfortable tempo and take breaks.

**Reflection:** Was it easier to follow the beat by listening, counting or tapping?$lesson$,8,1),
('dance-foundations','movement-and-coordination','Movement and coordination','Explore simple movement patterns with attention to balance and space.','practice',
$lesson$## Start with control

Good movement begins with awareness of your surroundings and a pace that feels manageable. Make sure you have a clear space, begin with familiar movements, notice how your balance changes, and pause between attempts.

Do not force a stretch or continue through pain. A dance teacher can help you learn technique and adapt movements safely.

**Reflection:** Which movement felt most natural to coordinate?$lesson$,10,2),
('rap-and-diction','clear-articulation','Clear articulation','Explore how consonants, vowels and pacing make words easier to understand.','practice',
$lesson$## Let the words be clear

Articulation is about making words understandable, not speaking as quickly as possible. Read a short paragraph at a relaxed pace. Repeat it while making each word clear, then try it with a gentle rhythmic pulse.

Keep your jaw and voice relaxed; pause whenever you need.

**Reflection:** Which words became clearer when you slowed down?$lesson$,8,1),
('rap-and-diction','rhythm-and-flow','Rhythm and flow','Notice how syllables fit into a beat and how pauses shape delivery.','reading',
$lesson$## Fit words to the rhythm

Flow comes from the relationship between words, syllables, timing and pauses. Listen to a short, clean verse and notice where syllables sit against the beat. Speak a short original sentence over a gentle pulse, changing the pauses rather than trying to go faster.

**Reflection:** How did changing the pauses affect the rhythm?$lesson$,10,2),
('performance-foundations','expression-and-storytelling','Expression and storytelling','Explore how intention, focus and expression help communicate a performance.','reading',
$lesson$## Perform with intention

A performance communicates an idea. Before rehearsing a section, ask what is happening in the song, which words or musical moments matter most, and what expression would communicate the idea clearly.

Try a small section and focus on one intention at a time. You do not need exaggerated gestures.

**Reflection:** What did you want the audience to understand?$lesson$,10,1),
('performance-foundations','ensemble-awareness','Ensemble awareness','Learn how listening and shared timing support a group performance.','reading',
$lesson$## Work as an ensemble

A group performance depends on listening as much as individual preparation. Notice the shared tempo, the beginning and ending of movements, and the space each performer needs. During rehearsal, pay attention to cues and give others room to contribute.

**Reflection:** What helps a group feel coordinated?$lesson$,10,2)
) as v(course_slug,slug,title,summary,lesson_type,content_markdown,minutes,sort_order)
on c.slug=v.course_slug
on conflict (course_id,slug) do nothing;

insert into public.kiki_training_exercises
(course_id,title,category,instructions_markdown,estimated_minutes,sort_order,status,safety_note)
select c.id,v.title,v.category,v.instructions_markdown,v.minutes,v.sort_order,'published',v.safety_note
from (values
('vocal-foundations','Listening pause','vocal','Choose a short, comfortable song section. Listen once without singing. Listen again and notice melody, phrasing and changes in pitch. Write down one thing you noticed.',5,1,'Keep the volume comfortable. You can complete this by listening only.'),
('vocal-foundations','Gentle voice check-in','vocal','Speak a sentence at your natural volume. If comfortable, add a gentle hum. Notice whether your voice feels relaxed; do not push for louder or higher sounds.',5,2,'Stop if your throat feels uncomfortable. Do not force your range or volume.'),
('dance-foundations','Beat and count','dance','Choose a song with a clear beat. Listen and count along, or tap a gentle pulse. Repeat at a comfortable tempo.',5,1,'This can be completed seated. Keep movement light and take breaks.'),
('dance-foundations','Movement reflection','dance','Review a familiar, simple movement phrase at a comfortable pace. Focus on remembering the sequence and noticing your balance, rather than speed.',8,2,'Use a clear space, avoid forced stretches and stop if anything hurts.'),
('rap-and-diction','Clear words','rap_diction','Read a short paragraph slowly. Repeat it with clear pronunciation, then notice whether a gentle rhythm changes your delivery.',5,1,'Keep your jaw and voice relaxed. Pause if you feel tension.'),
('performance-foundations','Performance intention','performance','Listen to a short song section and write one sentence about what you want the audience to understand. Choose one expression or gesture that supports that idea.',5,1,'There is no single correct way to express a song. Choose what feels authentic and comfortable.'),
('performance-foundations','Practice reflection','reflection','Write down one thing you learned, one thing you would like to revisit and one thing you enjoyed. Progress is not a competition.',5,1,'Keep reflections constructive and kind to yourself.')
) as v(course_slug,title,category,instructions_markdown,minutes,sort_order,safety_note)
join public.kiki_training_courses c on c.slug=v.course_slug
on conflict do nothing;

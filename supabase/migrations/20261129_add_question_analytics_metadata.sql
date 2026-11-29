-- Metadata lets professor analytics group questions by assessment part/objective.
alter table public.quiz_questions
  add column if not exists part_name text,
  add column if not exists learning_objective text,
  add column if not exists source_material_id text;

alter table public.quizzes
  add column if not exists allow_chatbot boolean not null default false;

alter table public.quizzes
  add column if not exists include_answer_key boolean not null default true;

create index if not exists quiz_attempt_answers_question_id_idx
  on public.quiz_attempt_answers(question_id);

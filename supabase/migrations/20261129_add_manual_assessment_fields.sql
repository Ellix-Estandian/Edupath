alter table public.quizzes
  add column if not exists assessment_type text not null default 'Quiz',
  add column if not exists allow_chatbot boolean not null default false,
  add column if not exists include_answer_key boolean not null default true;

alter table public.quizzes
  add constraint quizzes_assessment_type_valid
  check (assessment_type in ('Quiz', 'Exam'));

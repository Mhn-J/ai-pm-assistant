-- ============================================================
-- AI 产品经理学习助手 · 学习中心新增表（v2）
-- 在 Supabase SQL Editor 中整体执行一次
-- ============================================================

-- 1. 每日打卡
create table if not exists public.checkins (
  user_id uuid not null references auth.users (id) on delete cascade,
  check_date date not null,
  minutes int not null default 0,
  created_at timestamptz not null default now(),
  primary key (user_id, check_date)
);

-- 2. 用户设置（学习目标档位 / 每日时长 / DeepSeek key，仅本人可读）
create table if not exists public.user_settings (
  user_id uuid primary key references auth.users (id) on delete cascade,
  goal_tier text not null default 'job',
  daily_minutes int not null default 60,
  deepseek_key text,
  updated_at timestamptz not null default now()
);

-- 3. 实战作业与 AI 批改
create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  project_id text not null,
  content text not null default '',
  ai_score text,
  ai_feedback text,
  status text not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================
-- 安全策略与权限
-- ============================================================
alter table public.checkins enable row level security;
alter table public.user_settings enable row level security;
alter table public.assignments enable row level security;

create policy "checkins owner" on public.checkins
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "settings owner" on public.user_settings
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "assignments owner" on public.assignments
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

grant usage on schema public to anon, authenticated, service_role;
grant select, insert, update, delete on public.checkins to authenticated;
grant select, insert, update, delete on public.user_settings to authenticated;
grant select, insert, update, delete on public.assignments to authenticated;
grant all on all tables in schema public to service_role;

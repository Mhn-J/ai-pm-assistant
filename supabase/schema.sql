-- ============================================================
-- AI 产品经理学习助手 · 云端数据库结构 v1.0
-- 使用方法：在 Supabase 项目的 SQL Editor 中整体执行一次
-- ============================================================

-- 1. 资讯表（每日自动抓取入库）
create table if not exists public.news_items (
  id uuid primary key default gen_random_uuid(),
  source text not null default '',
  title text not null,
  title_zh text,                        -- 英文资讯的中文标题（自动翻译）
  summary text not null default '',
  summary_zh text,                      -- 英文资讯的中文摘要（自动翻译）
  full_text_en text,                    -- 英文原文全文（来自 RSS，供按需全文翻译）
  link text not null unique,
  category text not null default '行业动态',
  lang text not null default 'zh',
  full_text_zh text,                    -- 全文翻译缓存（按需翻译后保存）
  pub_date timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_news_pub_date on public.news_items (pub_date desc);
create index if not exists idx_news_category on public.news_items (category);

-- 2. 用户资料
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default 'AI PM 学习者',
  streak_days int not null default 0,
  last_check_in date,
  created_at timestamptz not null default now()
);

-- 3. 收藏
create table if not exists public.favorites (
  user_id uuid not null references auth.users (id) on delete cascade,
  news_id uuid not null references public.news_items (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, news_id)
);

-- 4. 已读状态
create table if not exists public.read_states (
  user_id uuid not null references auth.users (id) on delete cascade,
  news_id uuid not null references public.news_items (id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (user_id, news_id)
);

-- 5. 学习进度（第 2 期学习中心使用，先建好表）
create table if not exists public.lesson_progress (
  user_id uuid not null references auth.users (id) on delete cascade,
  lesson_id text not null,
  completed boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, lesson_id)
);

-- ============================================================
-- 安全策略（行级安全 RLS）
-- ============================================================
alter table public.news_items enable row level security;
alter table public.profiles enable row level security;
alter table public.favorites enable row level security;
alter table public.read_states enable row level security;
alter table public.lesson_progress enable row level security;

-- 资讯：所有人可读，写入仅允许服务端（service key 自动绕过 RLS）
create policy "news readable by all" on public.news_items for select using (true);

-- 资讯：登录用户仅可写回"全文翻译缓存"一列（用于按需全文翻译后缓存）
revoke update on public.news_items from anon, authenticated;
grant update (full_text_zh) on public.news_items to authenticated;
create policy "news translate cache updatable" on public.news_items
  for update using (true) with check (true);

-- 用户资料：仅本人可读写
create policy "profile readable by owner" on public.profiles for select using (auth.uid() = id);
create policy "profile updatable by owner" on public.profiles for update using (auth.uid() = id);

-- 收藏 / 已读 / 学习进度：仅本人可读写
create policy "favorites owner" on public.favorites
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "read_states owner" on public.read_states
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "lesson_progress owner" on public.lesson_progress
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 注册后自动创建用户资料
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id) values (new.id) on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============================================================
-- 显式权限授予（兼容未启用默认授权的新项目）
-- ============================================================
grant usage on schema public to anon, authenticated, service_role;
grant select on public.news_items to anon, authenticated;
grant update (full_text_zh) on public.news_items to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, delete on public.favorites to authenticated;
grant select, insert, delete on public.read_states to authenticated;
grant select, insert, update on public.lesson_progress to authenticated;
grant all on all tables in schema public to service_role;

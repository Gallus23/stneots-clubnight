-- ============================================================
-- Club Night — Supabase Schema
-- Run this in your Supabase project SQL editor
-- ============================================================

-- Players
create table if not exists players (
  id bigint primary key generated always as identity,
  name text not null,
  handle text unique not null,
  color text not null,
  sessions int default 0,
  total_points int default 0,
  wins int default 0,
  photo_url text,
  created_at timestamptz default now()
);

-- ============================================================
-- ⚠️  MIGRATION — run these if upgrading an existing database
--    (safe to run even if columns already exist)
-- ============================================================
alter table players add column if not exists total_points int default 0;
alter table players add column if not exists wins int default 0;
alter table players add column if not exists photo_url text;

-- ============================================================
-- RPC function — atomic increment of player stats
-- Prevents race conditions when multiple games finish at once
-- ============================================================
create or replace function increment_player_stats(
  p_id     bigint,
  p_points int,
  p_wins   int
)
returns void
language sql
security definer
as $$
  update players
  set
    total_points = total_points + p_points,
    wins         = wins         + p_wins
  where id = p_id;
$$;

-- Courts
create table if not exists courts (
  id bigint primary key generated always as identity,
  name text not null,
  max_players int default 4,
  created_at timestamptz default now()
);

-- Who is on which court right now
create table if not exists court_players (
  court_id bigint references courts(id) on delete cascade,
  player_id bigint references players(id) on delete cascade,
  joined_at timestamptz default now(),
  primary key (court_id, player_id)
);

-- Waiting list
create table if not exists waiting_list (
  id bigint primary key generated always as identity,
  player_id bigint references players(id) on delete cascade,
  joined_at timestamptz default now()
);

-- Per-court score history
create table if not exists score_history (
  id bigint primary key generated always as identity,
  court_id bigint references courts(id) on delete cascade,
  team1_label text,
  team2_label text,
  score1 int,
  score2 int,
  recorded_at timestamptz default now()
);

-- Past session history (nights)
create table if not exists session_history (
  id bigint primary key generated always as identity,
  date_label text,
  detail text,
  player_ids bigint[] default '{}',
  created_at timestamptz default now()
);

-- ============================================================
-- Row Level Security — open policies (tighten with auth later)
-- ============================================================
alter table players        enable row level security;
alter table courts         enable row level security;
alter table court_players  enable row level security;
alter table waiting_list   enable row level security;
alter table score_history  enable row level security;
alter table session_history enable row level security;

create policy "public access" on players        for all using (true) with check (true);
create policy "public access" on courts         for all using (true) with check (true);
create policy "public access" on court_players  for all using (true) with check (true);
create policy "public access" on waiting_list   for all using (true) with check (true);
create policy "public access" on score_history  for all using (true) with check (true);
create policy "public access" on session_history for all using (true) with check (true);

-- ============================================================
-- Seed data (matches original hardcoded state — delete if not needed)
-- ============================================================
insert into players (name, handle, color, sessions) values
  ('Aisha Khan',     'aisha_k',  '#f0c430', 14),
  ('Marcus Lee',     'marclee',  '#2ecc71',  9),
  ('Priya Patel',    'priya_p',  '#3498db', 22),
  ('Tom Wright',     'tomw',     '#e05c2a',  6),
  ('Lily Chen',      'lilyc',    '#9b59b6', 17),
  ('James Obi',      'james_o',  '#e74c3c',  3),
  ('Sofia Reyes',    'sofia_r',  '#1abc9c', 11),
  ('Kwame Asante',   'kwame_a',  '#f39c12',  7),
  ('Hannah Müller',  'hannahm',  '#e91e63', 19),
  ('Ravi Sharma',    'ravi_s',   '#00bcd4',  5),
  ('Cleo Dubois',    'cleo_d',   '#f0c430', 13),
  ('Tariq Nasser',   'tariq_n',  '#e05c2a',  8),
  ('Yuki Tanaka',    'yuki_t',   '#2ecc71', 24),
  ('Amara Diallo',   'amara_d',  '#3498db',  2),
  ('Leo Fernández',  'leo_f',    '#9b59b6', 16),
  ('Nadia Kowalski', 'nadia_k',  '#e74c3c', 10);

insert into courts (name, max_players) values
  ('Court 1', 4),
  ('Court 2', 4),
  ('Court 3', 4);

insert into session_history (date_label, detail, player_ids) values
  ('Thu 8 May',  '3 courts · 2 hrs',   '{1,2,3,4,5}'),
  ('Mon 5 May',  '2 courts · 1.5 hrs', '{1,3,6}'),
  ('Sat 3 May',  '3 courts · 2 hrs',   '{2,4,5,6}'),
  ('Wed 30 Apr', '3 courts · 2 hrs',   '{1,2,3,4}');

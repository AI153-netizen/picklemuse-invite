-- =====================================================================
-- 피클뮤즈 초대장 — Supabase 스키마 v1 (한 번에 붙여넣고 Run!)
-- 사용법: Supabase Dashboard → 왼쪽 "SQL Editor" → New query
--        → 이 파일 내용을 통째로 붙여넣기 → 오른쪽 아래 "Run" 클릭
-- 성공하면 "Success. No rows returned" 가 나와요.
-- 여러 번 다시 Run 해도 안전하도록(idempotent) 작성했어요.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 0) 준비: SHA-256 해시용 pgcrypto 확장 (Supabase에는 extensions 스키마에 설치)
-- ---------------------------------------------------------------------
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------------
-- 1) 초대장 테이블
--    service : pickle | muse | ai | sub(구독·클라우드) | life
--    kind    : link(초대 링크) | code(초대 코드)
--    pw_hash : 4자리 비밀번호의 SHA-256 해시 (원문 비밀번호는 저장하지 않음!)
-- ---------------------------------------------------------------------
create table if not exists public.invites (
  id            text        primary key,
  service       text        not null check (service in ('pickle','muse','ai','sub','life')),
  sub_service   text        not null default '',
  title         text        not null default '',
  value         text        not null,
  kind          text        not null default 'code' check (kind in ('link','code')),
  nickname      text        not null default '',
  qty           integer     check (qty is null or (qty >= 0 and qty <= 99)),
  expires_at    date,
  works_count   integer     not null default 0 check (works_count >= 0),
  report_count  integer     not null default 0 check (report_count >= 0),
  is_closed     boolean     not null default false,
  pw_hash       text        not null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

comment on table public.invites is '피클뮤즈 초대장 — 글 원본 테이블(pw_hash 포함, 직접 조회 불가 / RPC로만 변경)';

create index if not exists invites_created_at_idx on public.invites (created_at desc);

-- ---------------------------------------------------------------------
-- 2) 신고·작동해요 중복 방지 이벤트 로그
--    같은 브라우저(client_id)가 같은 글에 '작동해요'/'마감됐어요'를
--    한 번씩만 누를 수 있게 기록해요.
-- ---------------------------------------------------------------------
create table if not exists public.invite_events (
  seq         bigint      generated always as identity primary key,
  invite_id   text        not null references public.invites(id) on delete cascade,
  client_id   text        not null check (char_length(client_id) between 6 and 64),
  event_type  text        not null check (event_type in ('works','report')),
  created_at  timestamptz not null default now(),
  constraint invite_events_once unique (invite_id, client_id, event_type)
);

create index if not exists invite_events_invite_idx on public.invite_events (invite_id);

comment on table public.invite_events is '작동해요/마감됐어요 중복 방지용 (같은 기기 1회 제한)';

-- ---------------------------------------------------------------------
-- 3) 공개 뷰: pw_hash 를 뺀 안전한 컬럼만 노출
--    프론트엔드는 invites 테이블이 아니라 이 invites_public 뷰만 읽어요.
--    (뷰는 소유자(postgres) 권한으로 동작하므로 anon에게 invites 원본 권한을 줄 필요가 없어요.
--     rls 로 invites 테이블 직접 조회가 막혀 있어도 이 뷰를 통하면 pw_hash를 뺀 컬럼만 보여요.
--     ※ Supabase Security Advisor 가 'Security Definer View' 경고를 띄울 수 있는데,
--       이 뷰는 pw_hash를 가리기 위한 의도적인 설계이며 invites 테이블 자체에는 anon 권한이 없습니다.)
-- ---------------------------------------------------------------------
create or replace view public.invites_public as
select
  id, service, sub_service, title, value, kind, nickname, qty, expires_at,
  works_count, report_count, is_closed, created_at, updated_at
from public.invites;

-- ---------------------------------------------------------------------
-- 4) 권한 & RLS
--    - 누구나(SELECT): invites_public 뷰만 가능 (pw_hash 절대 노출 안 됨)
--    - INSERT/UPDATE/DELETE: 아래 RPC(함수)로만 가능
-- ---------------------------------------------------------------------
alter table public.invites       enable row level security;
alter table public.invite_events enable row level security;

grant usage on schema public to anon, authenticated;

revoke all on public.invites       from anon, authenticated;
revoke all on public.invite_events from anon, authenticated;

do $$
declare r record;
begin
  for r in select sequencename from pg_sequences where schemaname = 'public' and sequencename like 'invite_events%' loop
    execute format('revoke all on sequence public.%I from anon, authenticated', r.sequencename);
  end loop;
end $$;

grant select on public.invites_public to anon, authenticated;

-- ---------------------------------------------------------------------
-- 5) 내부 검증 헬퍼 — 문제 없으면 null, 문제가 있으면 오류 코드 반환
--    (서버 측 금칙어 / 전화번호 / 링크 / 길이 검증)
-- ---------------------------------------------------------------------
create or replace function public._pm_validate(
  p_service     text,
  p_sub_service text,
  p_title       text,
  p_value       text,
  p_nickname    text,
  p_qty         integer,
  p_password    text
) returns text
language plpgsql
immutable
set search_path = public, extensions
as $$
declare
  v_check text;
begin
  if p_service is null or p_service not in ('pickle','muse','ai','sub','life') then
    return 'invalid_service';
  end if;

  if char_length(btrim(coalesce(p_sub_service,''))) > 24 then
    return 'sub_too_long';
  end if;
  if p_service in ('ai','sub','life') and btrim(coalesce(p_sub_service,'')) = '' then
    return 'sub_required';
  end if;

  if p_value is null or btrim(p_value) = '' then
    return 'value_required';
  end if;
  if char_length(btrim(p_value)) < 4 then
    return 'value_too_short';
  end if;
  if char_length(btrim(p_value)) > 400 then
    return 'value_too_long';
  end if;
  if btrim(p_value) ~* '^https?://' and btrim(p_value) !~* '^https?://[^\s]+$' then
    return 'invalid_link';
  end if;

  if char_length(btrim(coalesce(p_title,''))) > 60 then
    return 'title_too_long';
  end if;
  if char_length(btrim(coalesce(p_nickname,''))) > 16 then
    return 'nickname_too_long';
  end if;
  if p_qty is not null and (p_qty < 0 or p_qty > 99) then
    return 'invalid_qty';
  end if;
  if p_password is null or p_password !~ '^\d{4}$' then
    return 'invalid_password';
  end if;

  -- 금칙어 / 전화번호 검사 (URL 부분은 빼고 검사)
  v_check := btrim(coalesce(p_title,'')) || ' ' || btrim(coalesce(p_nickname,'')) || ' ' ||
             btrim(coalesce(p_sub_service,'')) || ' ' ||
             regexp_replace(btrim(coalesce(p_value,'')), 'https?://\S+', ' ', 'g');

  if v_check ~* '(카지노|바카라|도박|토토|먹튀|대포통장|불법\s*대출)' then
    return 'banned_word';
  end if;
  if v_check ~ '(?:\+?82[-\s.]?)?0?1[016789][-\s.]?\d{3,4}[-\s.]?\d{4}' then
    return 'phone_number';
  end if;

  return null;
end;
$$;

revoke all on function public._pm_validate(text,text,text,text,text,integer,text) from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- 6) RPC 함수들 (모두 jsonb 반환: 성공 {"ok":true, ...} / 실패 {"ok":false,"error":"코드"})
--    기존 버전이 남지 않도록 먼저 정리
-- ---------------------------------------------------------------------
drop function if exists public.create_invite(text,text,text,text,text,integer,date,text,text);
drop function if exists public.update_invite(text,text,text,text,text,text,text,integer,date);
drop function if exists public.toggle_close_invite(text,text,boolean);
drop function if exists public.delete_invite(text,text);
drop function if exists public.verify_invite_password(text,text);
drop function if exists public.mark_invite_works(text,text);
drop function if exists public.report_invite_closed(text,text);

-- 6-1) 초대장 등록
create or replace function public.create_invite(
  p_service     text,
  p_value       text,
  p_sub_service text    default '',
  p_title       text    default '',
  p_nickname    text    default '',
  p_qty         integer default null,
  p_expires_at  date    default null,
  p_password    text    default null,
  p_id          text    default null
) returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_err   text;
  v_id    text;
  v_value text := btrim(coalesce(p_value,''));
  v_kind  text;
  v_sub   text := btrim(coalesce(p_sub_service,''));
  v_title text := btrim(coalesce(p_title,''));
  v_nick  text := btrim(coalesce(p_nickname,''));
begin
  v_err := public._pm_validate(p_service, v_sub, v_title, v_value, v_nick, p_qty, p_password);
  if v_err is not null then
    return jsonb_build_object('ok', false, 'error', v_err);
  end if;

  if p_service in ('pickle','muse') then
    v_sub := '';
  end if;

  if v_value ~* '^https?://' then
    v_kind := 'link';
  else
    v_kind := 'code';
    v_value := regexp_replace(v_value, '\s+', ' ', 'g');
  end if;

  if p_expires_at is not null and p_expires_at < current_date then
    return jsonb_build_object('ok', false, 'error', 'invalid_expires');
  end if;

  if p_id is not null and p_id ~ '^[A-Za-z0-9_-]{6,40}$' then
    v_id := p_id;
  else
    v_id := 'p_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 16);
  end if;

  begin
    insert into public.invites
      (id, service, sub_service, title, value, kind, nickname, qty, expires_at, pw_hash)
    values
      (v_id, p_service, v_sub, v_title, v_value, v_kind, v_nick, p_qty, p_expires_at,
       encode(digest(p_password, 'sha256'), 'hex'));
  exception when unique_violation then
    -- 같은 id가 이미 있으면 새 id로 한 번 더 시도
    v_id := 'p_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 16);
    insert into public.invites
      (id, service, sub_service, title, value, kind, nickname, qty, expires_at, pw_hash)
    values
      (v_id, p_service, v_sub, v_title, v_value, v_kind, v_nick, p_qty, p_expires_at,
       encode(digest(p_password, 'sha256'), 'hex'));
  end;

  return jsonb_build_object('ok', true, 'id', v_id);
end;
$$;

-- 6-2) 초대장 수정 (비밀번호 해시 일치 시에만)
create or replace function public.update_invite(
  p_id          text,
  p_password    text,
  p_service     text,
  p_value       text,
  p_sub_service text    default '',
  p_title       text    default '',
  p_nickname    text    default '',
  p_qty         integer default null,
  p_expires_at  date    default null
) returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_hash  text;
  v_err   text;
  v_value text := btrim(coalesce(p_value,''));
  v_kind  text;
  v_sub   text := btrim(coalesce(p_sub_service,''));
  v_title text := btrim(coalesce(p_title,''));
  v_nick  text := btrim(coalesce(p_nickname,''));
begin
  select pw_hash into v_hash from public.invites where id = p_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  if v_hash is distinct from encode(digest(coalesce(p_password,''), 'sha256'), 'hex') then
    return jsonb_build_object('ok', false, 'error', 'wrong_password');
  end if;

  v_err := public._pm_validate(p_service, v_sub, v_title, v_value, v_nick, p_qty, p_password);
  if v_err is not null then
    return jsonb_build_object('ok', false, 'error', v_err);
  end if;

  if p_service in ('pickle','muse') then
    v_sub := '';
  end if;

  if v_value ~* '^https?://' then
    v_kind := 'link';
  else
    v_kind := 'code';
    v_value := regexp_replace(v_value, '\s+', ' ', 'g');
  end if;

  update public.invites
     set service     = p_service,
         sub_service = v_sub,
         title       = v_title,
         value       = v_value,
         kind        = v_kind,
         nickname    = v_nick,
         qty         = p_qty,
         expires_at  = p_expires_at,
         updated_at  = now()
   where id = p_id;

  return jsonb_build_object('ok', true, 'id', p_id);
end;
$$;

-- 6-3) 마감 / 다시 열기 (비밀번호 해시 일치 시에만)
create or replace function public.toggle_close_invite(
  p_id       text,
  p_password text,
  p_close    boolean default null
) returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_hash   text;
  v_closed boolean;
  v_new    boolean;
begin
  select pw_hash, is_closed into v_hash, v_closed
    from public.invites where id = p_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  if v_hash is distinct from encode(digest(coalesce(p_password,''), 'sha256'), 'hex') then
    return jsonb_build_object('ok', false, 'error', 'wrong_password');
  end if;

  v_new := coalesce(p_close, not v_closed);

  update public.invites
     set is_closed = v_new, updated_at = now()
   where id = p_id;

  return jsonb_build_object('ok', true, 'is_closed', v_new);
end;
$$;

-- 6-4) 삭제 (비밀번호 해시 일치 시에만)
create or replace function public.delete_invite(
  p_id       text,
  p_password text
) returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_hash text;
begin
  select pw_hash into v_hash from public.invites where id = p_id;
  if not found then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  if v_hash is distinct from encode(digest(coalesce(p_password,''), 'sha256'), 'hex') then
    return jsonb_build_object('ok', false, 'error', 'wrong_password');
  end if;

  delete from public.invites where id = p_id;  -- invite_events는 cascade 삭제

  return jsonb_build_object('ok', true);
end;
$$;

-- 6-5) 비밀번호 확인 (수정 화면을 열기 전에 미리 검증)
create or replace function public.verify_invite_password(
  p_id       text,
  p_password text
) returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_hash text;
begin
  select pw_hash into v_hash from public.invites where id = p_id;
  if not found then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  if v_hash is distinct from encode(digest(coalesce(p_password,''), 'sha256'), 'hex') then
    return jsonb_build_object('ok', false, 'error', 'wrong_password');
  end if;
  return jsonb_build_object('ok', true);
end;
$$;

-- 6-6) '작동해요' — works_count + 1, qty > 0 이면 자동 -1 (0이 되면 한도 소진)
--      같은 client_id 는 1회만 (invite_events 로 중복 차단)
create or replace function public.mark_invite_works(
  p_id        text,
  p_client_id text
) returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_qty     integer;
  v_works   integer;
  v_closed  boolean;
  v_exp     date;
  v_client  text := btrim(coalesce(p_client_id,''));
  v_n       integer;
  v_qty_new integer;
begin
  if char_length(v_client) < 6 or char_length(v_client) > 64 then
    return jsonb_build_object('ok', false, 'error', 'invalid_client');
  end if;

  select qty, works_count, is_closed, expires_at
    into v_qty, v_works, v_closed, v_exp
    from public.invites where id = p_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  if v_closed then
    return jsonb_build_object('ok', false, 'error', 'closed');
  end if;
  if v_exp is not null and v_exp < current_date then
    return jsonb_build_object('ok', false, 'error', 'expired');
  end if;
  if v_qty is not null and v_qty <= 0 then
    return jsonb_build_object('ok', false, 'error', 'sold_out');
  end if;

  insert into public.invite_events (invite_id, client_id, event_type)
  values (p_id, v_client, 'works')
  on conflict on constraint invite_events_once do nothing;
  get diagnostics v_n = row_count;

  if v_n = 0 then
    return jsonb_build_object('ok', false, 'error', 'duplicate',
                              'works_count', v_works, 'qty', v_qty);
  end if;

  v_qty_new := case when v_qty is null then null else greatest(v_qty - 1, 0) end;

  update public.invites
     set works_count = works_count + 1,
         qty         = v_qty_new,
         updated_at  = now()
   where id = p_id;

  return jsonb_build_object('ok', true,
                            'works_count', v_works + 1,
                            'qty', v_qty_new,
                            'sold_out', coalesce(v_qty_new = 0, false));
end;
$$;

-- 6-7) '마감됐어요' — report_count + 1, 3회 이상이면 suspect = true ('마감 의심')
--      같은 client_id 는 1회만
create or replace function public.report_invite_closed(
  p_id        text,
  p_client_id text
) returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_reports integer;
  v_closed  boolean;
  v_client  text := btrim(coalesce(p_client_id,''));
  v_n       integer;
  v_new     integer;
begin
  if char_length(v_client) < 6 or char_length(v_client) > 64 then
    return jsonb_build_object('ok', false, 'error', 'invalid_client');
  end if;

  select report_count, is_closed
    into v_reports, v_closed
    from public.invites where id = p_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  if v_closed then
    return jsonb_build_object('ok', false, 'error', 'closed');
  end if;

  insert into public.invite_events (invite_id, client_id, event_type)
  values (p_id, v_client, 'report')
  on conflict on constraint invite_events_once do nothing;
  get diagnostics v_n = row_count;

  if v_n = 0 then
    return jsonb_build_object('ok', false, 'error', 'duplicate', 'report_count', v_reports);
  end if;

  v_new := v_reports + 1;

  update public.invites
     set report_count = v_new,
         updated_at   = now()
   where id = p_id;

  return jsonb_build_object('ok', true,
                            'report_count', v_new,
                            'suspect', v_new >= 3);
end;
$$;

-- ---------------------------------------------------------------------
-- 7) 권한: anon(공개 브라우저 키) / authenticated 가 RPC만 실행 가능
-- ---------------------------------------------------------------------
revoke all on function public.create_invite(text,text,text,text,text,integer,date,text,text) from public;
revoke all on function public.update_invite(text,text,text,text,text,text,text,integer,date)      from public;
revoke all on function public.toggle_close_invite(text,text,boolean)                              from public;
revoke all on function public.delete_invite(text,text)                                            from public;
revoke all on function public.verify_invite_password(text,text)                                   from public;
revoke all on function public.mark_invite_works(text,text)                                        from public;
revoke all on function public.report_invite_closed(text,text)                                     from public;

grant execute on function public.create_invite(text,text,text,text,text,integer,date,text,text)          to anon, authenticated, service_role;
grant execute on function public.update_invite(text,text,text,text,text,text,text,integer,date)           to anon, authenticated, service_role;
grant execute on function public.toggle_close_invite(text,text,boolean)                                   to anon, authenticated, service_role;
grant execute on function public.delete_invite(text,text)                                                 to anon, authenticated, service_role;
grant execute on function public.verify_invite_password(text,text)                                        to anon, authenticated, service_role;
grant execute on function public.mark_invite_works(text,text)                                             to anon, authenticated, service_role;
grant execute on function public.report_invite_closed(text,text)                                          to anon, authenticated, service_role;

-- PostgREST(자동 REST API)가 방금 만든 함수·뷰를 바로 알도록 스키마 캐시 새로고침
notify pgrst, 'reload schema';

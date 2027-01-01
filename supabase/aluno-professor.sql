-- Recompõe: vínculo entre professor e aluno
-- Rode depois do schema.sql: Supabase > SQL Editor > New query, cole tudo e clique em Run.
-- Pode rodar de novo sem perder dados.
--
-- Quem pode o quê:
--   professor: cria convites, envia fichas a quem aceitou e lê só os treinos que o aluno autorizou
--   aluno:     aceita o convite, lê as fichas que recebeu e decide se mostra os treinos
--   os dois:   encerram o vínculo quando quiserem; fichas e treinos compartilhados saem junto
-- Peso, exames, água e alimentação não passam por estas tabelas.

create table if not exists public.vinculos (
  id uuid primary key default gen_random_uuid(),
  professor uuid not null references auth.users(id) on delete cascade,
  aluno uuid references auth.users(id) on delete cascade,
  codigo text unique,                         -- some quando o convite é aceito
  nome_professor text not null check (char_length(nome_professor) between 1 and 60),
  nome_aluno text not null check (char_length(nome_aluno) between 1 and 60),
  ver_treinos boolean not null default false, -- só o aluno muda
  criado_em timestamptz not null default now(),
  expira_em timestamptz not null default now() + interval '7 days',
  aceito_em timestamptz,
  check (aluno is null or aluno <> professor)
);
create index if not exists vinculos_professor on public.vinculos(professor);
-- um professor por aluno
create unique index if not exists vinculos_aluno on public.vinculos(aluno) where aluno is not null;

create table if not exists public.fichas_enviadas (
  id uuid primary key default gen_random_uuid(),
  vinculo uuid not null references public.vinculos(id) on delete cascade,
  nome text not null check (char_length(nome) between 1 and 80),
  exercicios jsonb not null check (jsonb_typeof(exercicios) = 'array' and pg_column_size(exercicios) < 20000),
  ordem smallint not null default 0,
  atualizado_em timestamptz not null default now()
);
create index if not exists fichas_enviadas_vinculo on public.fichas_enviadas(vinculo);

create table if not exists public.treinos_compartilhados (
  vinculo uuid not null references public.vinculos(id) on delete cascade,
  id text not null check (char_length(id) <= 40),
  inicio timestamptz not null,
  dados jsonb not null check (jsonb_typeof(dados) = 'object' and pg_column_size(dados) < 40000),
  primary key (vinculo, id)
);
create index if not exists treinos_compartilhados_inicio on public.treinos_compartilhados(vinculo, inicio desc);

-- ---------- acesso ----------
alter table public.vinculos enable row level security;
alter table public.fichas_enviadas enable row level security;
alter table public.treinos_compartilhados enable row level security;
revoke all on public.vinculos, public.fichas_enviadas, public.treinos_compartilhados from anon, authenticated;
-- vínculo só nasce e muda pelas funções abaixo
grant select, delete on public.vinculos to authenticated;
grant select, insert, update, delete on public.fichas_enviadas to authenticated;
grant select, insert, update, delete on public.treinos_compartilhados to authenticated;

drop policy if exists "partes leem" on public.vinculos;
create policy "partes leem" on public.vinculos for select to authenticated
  using ((select auth.uid()) in (professor, aluno));
drop policy if exists "partes encerram" on public.vinculos;
create policy "partes encerram" on public.vinculos for delete to authenticated
  using ((select auth.uid()) in (professor, aluno));

drop policy if exists "partes leem" on public.fichas_enviadas;
create policy "partes leem" on public.fichas_enviadas for select to authenticated
  using (exists (select 1 from public.vinculos v where v.id = vinculo and (select auth.uid()) in (v.professor, v.aluno)));
drop policy if exists "professor envia" on public.fichas_enviadas;
create policy "professor envia" on public.fichas_enviadas for insert to authenticated
  with check (exists (select 1 from public.vinculos v where v.id = vinculo and v.professor = (select auth.uid()) and v.aluno is not null));
drop policy if exists "professor altera" on public.fichas_enviadas;
create policy "professor altera" on public.fichas_enviadas for update to authenticated
  using (exists (select 1 from public.vinculos v where v.id = vinculo and v.professor = (select auth.uid())))
  with check (exists (select 1 from public.vinculos v where v.id = vinculo and v.professor = (select auth.uid()) and v.aluno is not null));
drop policy if exists "professor apaga" on public.fichas_enviadas;
create policy "professor apaga" on public.fichas_enviadas for delete to authenticated
  using (exists (select 1 from public.vinculos v where v.id = vinculo and v.professor = (select auth.uid())));

drop policy if exists "aluno cuida" on public.treinos_compartilhados;
create policy "aluno cuida" on public.treinos_compartilhados for all to authenticated
  using (exists (select 1 from public.vinculos v where v.id = vinculo and v.aluno = (select auth.uid())))
  with check (exists (select 1 from public.vinculos v where v.id = vinculo and v.aluno = (select auth.uid()) and v.ver_treinos and inicio >= v.aceito_em));
drop policy if exists "professor le com autorizacao" on public.treinos_compartilhados;
create policy "professor le com autorizacao" on public.treinos_compartilhados for select to authenticated
  using (exists (select 1 from public.vinculos v where v.id = vinculo and v.professor = (select auth.uid()) and v.ver_treinos));

-- ---------- funções chamadas pelo app ----------
create or replace function public.criar_convite(p_nome_professor text, p_nome_aluno text)
returns public.vinculos language plpgsql security definer set search_path = '' as $$
declare r public.vinculos; u uuid := auth.uid();
begin
  if u is null then raise exception 'Entre na sua conta.'; end if;
  delete from public.vinculos where professor = u and aluno is null and expira_em < now();
  if (select count(*) from public.vinculos where professor = u) >= 200 then raise exception 'Limite de 200 alunos e convites.'; end if;
  insert into public.vinculos (professor, codigo, nome_professor, nome_aluno)
  values (u, upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10)), trim(p_nome_professor), trim(p_nome_aluno))
  returning * into r;
  return r;
end $$;

-- mostra só o nome de quem convidou, para o aluno conferir antes de aceitar
create or replace function public.ver_convite(p_codigo text)
returns text language plpgsql stable security definer set search_path = '' as $$
declare n text;
begin
  if auth.uid() is null then raise exception 'Entre na sua conta.'; end if;
  select nome_professor into n from public.vinculos
   where codigo = upper(regexp_replace(p_codigo, '[^0-9A-Za-z]', '', 'g')) and aluno is null and expira_em > now() and professor <> auth.uid();
  return n;
end $$;

create or replace function public.aceitar_convite(p_codigo text, p_nome text, p_ver_treinos boolean)
returns public.vinculos language plpgsql security definer set search_path = '' as $$
declare r public.vinculos; u uuid := auth.uid();
begin
  if u is null then raise exception 'Entre na sua conta.'; end if;
  if exists (select 1 from public.vinculos where aluno = u) then raise exception 'Você já tem um professor. Encerre esse vínculo antes.'; end if;
  update public.vinculos set aluno = u, nome_aluno = trim(p_nome), ver_treinos = coalesce(p_ver_treinos, false), aceito_em = now(), codigo = null
   where codigo = upper(regexp_replace(p_codigo, '[^0-9A-Za-z]', '', 'g')) and aluno is null and expira_em > now() and professor <> u
  returning * into r;
  if r.id is null then raise exception 'Convite não encontrado ou vencido.'; end if;
  return r;
end $$;

-- desligar apaga na hora o que já tinha sido compartilhado
create or replace function public.definir_partilha(p_ver boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare v uuid;
begin
  update public.vinculos set ver_treinos = coalesce(p_ver, false) where aluno = auth.uid() returning id into v;
  if v is null then raise exception 'Você não tem professor vinculado.'; end if;
  if not coalesce(p_ver, false) then delete from public.treinos_compartilhados where vinculo = v; end if;
end $$;

revoke all on function public.criar_convite(text, text), public.ver_convite(text), public.aceitar_convite(text, text, boolean), public.definir_partilha(boolean) from public, anon;
grant execute on function public.criar_convite(text, text), public.ver_convite(text), public.aceitar_convite(text, text, boolean), public.definir_partilha(boolean) to authenticated;

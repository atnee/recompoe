-- Recompõe: banco de dados para o backup opcional na nuvem
-- Cole este arquivo inteiro em Supabase > SQL Editor > New query e clique em Run.
-- Cada pessoa só enxerga e altera as próprias linhas (Row Level Security).

-- ---------- perfil e consentimento ----------
create table if not exists public.perfis (
  usuario uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  sexo text check (sexo in ('M','F')),
  idade smallint check (idade between 10 and 120),
  altura_cm numeric(5,1),
  peso_kg numeric(5,1),
  atividade numeric(4,3),
  objetivo text check (objetivo in ('perder','manter','ganhar')),
  lembretes jsonb,
  consentimento_em timestamptz not null,
  atualizado_em timestamptz not null default now()
);

-- ---------- exames de composição corporal (Evolt ou manual) ----------
create table if not exists public.exames (
  id text not null,
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  data date not null,
  origem text not null default 'evolt' check (origem in ('evolt','manual')),
  peso_kg numeric(5,1),
  gordura_kg numeric(5,1),
  gordura_pct numeric(4,1),
  massa_magra_kg numeric(5,1),
  musculo_esqueletico_kg numeric(5,1),
  area_visceral_cm2 numeric(6,1),
  cintura_cm numeric(5,1),
  agua_kg numeric(5,1),
  tmb_kcal numeric(6,0),
  bwi numeric(3,1),
  dados jsonb not null,            -- relatório completo (referências, segmentos, recomendações)
  atualizado_em timestamptz not null default now(),
  primary key (usuario, id)
);
create index if not exists exames_usuario_data on public.exames(usuario, data);

-- ---------- exercícios criados pela pessoa ----------
create table if not exists public.exercicios_proprios (
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  nome text not null,
  grupo text not null,
  primary key (usuario, nome)
);

-- ---------- fichas ----------
create table if not exists public.fichas (
  id text not null,
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  nome text not null,
  ordem smallint not null default 0,
  atualizado_em timestamptz not null default now(),
  primary key (usuario, id)
);
create table if not exists public.fichas_exercicios (
  ficha_id text not null,
  ordem smallint not null,
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  exercicio text not null,
  series smallint,
  reps text,
  descanso_s smallint,
  primary key (usuario, ficha_id, ordem),
  foreign key (usuario, ficha_id) references public.fichas(usuario, id) on delete cascade
);

-- ---------- treinos e séries ----------
create table if not exists public.treinos (
  id text not null,
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  ficha_id text,                   -- sem chave estrangeira: a ficha pode ter sido apagada
  ficha_nome text,
  inicio timestamptz not null,
  fim timestamptz,
  atualizado_em timestamptz not null default now(),
  primary key (usuario, id)
);
create index if not exists treinos_usuario_inicio on public.treinos(usuario, inicio);
create table if not exists public.series (
  treino_id text not null,
  exercicio_ordem smallint not null,
  serie_ordem smallint not null,
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  exercicio text not null,
  tipo text not null default 'N' check (tipo in ('N','W','F','D')),
  carga numeric(6,2),
  reps numeric(6,2),
  duracao_s integer,
  descanso_s integer,
  recorde boolean not null default false,
  primary key (usuario, treino_id, exercicio_ordem, serie_ordem),
  foreign key (usuario, treino_id) references public.treinos(usuario, id) on delete cascade
);
create index if not exists series_usuario_exercicio on public.series(usuario, exercicio);

-- ---------- água ----------
create table if not exists public.agua (
  id text not null,
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  momento timestamptz not null,
  ml integer not null check (ml > 0 and ml <= 5000),
  primary key (usuario, id)
);
create index if not exists agua_usuario_momento on public.agua(usuario, momento);

-- ---------- alimentação ----------
create table if not exists public.alimentos_proprios (
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  nome text not null,
  kcal numeric(6,1), proteina numeric(6,1), carboidrato numeric(6,1), gordura numeric(6,1), fibra numeric(6,1),
  porcao_g numeric(6,1),
  primary key (usuario, nome)
);
create table if not exists public.refeicoes (
  id text not null,
  usuario uuid not null default auth.uid() references auth.users(id) on delete cascade,
  data date not null,
  refeicao smallint not null check (refeicao between 0 and 4),
  alimento text not null,
  gramas numeric(7,1),
  kcal numeric(7,1), proteina numeric(6,1), carboidrato numeric(6,1), gordura numeric(6,1), fibra numeric(6,1),
  primary key (usuario, id)
);
create index if not exists refeicoes_usuario_data on public.refeicoes(usuario, data);

-- ---------- segurança: cada pessoa só acessa as próprias linhas ----------
do $$
declare t text;
begin
  foreach t in array array['perfis','exames','exercicios_proprios','fichas','fichas_exercicios','treinos','series','agua','alimentos_proprios','refeicoes'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "dono" on public.%I', t);
    execute format('create policy "dono" on public.%I for all to authenticated using (usuario = auth.uid()) with check (usuario = auth.uid())', t);
  end loop;
end $$;

-- ---------- excluir a conta e todos os dados (chamado pelo app) ----------
create or replace function public.excluir_minha_conta()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'não autenticado';
  end if;
  delete from auth.users where id = auth.uid();   -- apaga em cascata todas as tabelas acima
end;
$$;
revoke all on function public.excluir_minha_conta() from public, anon;
grant execute on function public.excluir_minha_conta() to authenticated;

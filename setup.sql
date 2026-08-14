-- ============================================================
-- setup.sql | Estrutura do painel do portfolio
-- ------------------------------------------------------------
-- Rode este arquivo inteiro no Supabase:
--   Dashboard > SQL Editor > New query > cole > Run
--
-- Pode rodar mais de uma vez sem problema: tudo usa
-- IF NOT EXISTS ou DROP antes de criar.
-- ============================================================


-- ============================================================
-- 1. TABELAS
-- ============================================================

-- Eventos do site: visitas, cliques e visualizacoes de video
create table if not exists public.portfolio_events (
  id          uuid primary key default gen_random_uuid(),
  event_type  text not null,          -- page_view, button_click ou video_view
  event_name  text,                   -- nome do botao, ou id do video no YouTube
  session_id  text,                   -- identifica o visitante, usado na contagem de unicos
  page_path   text,                   -- caminho da pagina onde o evento aconteceu
  metadata    jsonb default '{}'::jsonb,  -- extras: title, brand, category
  created_at  timestamptz not null default now()
);

-- Mensagens de contato recebidas pelo site
create table if not exists public.portfolio_leads (
  id          uuid primary key default gen_random_uuid(),
  name        text,
  email       text,
  phone       text,
  brand       text,
  budget      text,
  message     text,
  source      text,                   -- contact ou popup
  created_at  timestamptz not null default now()
);


-- ============================================================
-- 2. INDICES
-- O painel ordena e filtra sempre por created_at, e agrupa
-- os eventos por tipo. Estes indices mantem a leitura rapida
-- conforme a tabela cresce.
-- ============================================================

create index if not exists idx_events_created_at on public.portfolio_events (created_at desc);
create index if not exists idx_events_type       on public.portfolio_events (event_type);
create index if not exists idx_leads_created_at  on public.portfolio_leads  (created_at desc);


-- ============================================================
-- 3. ROW LEVEL SECURITY
--
-- Com o RLS ligado e sem nenhuma policy, ninguem le nada.
-- Abaixo liberamos SELECT apenas para o papel authenticated,
-- ou seja, apenas para quem fez login no painel.
--
-- IMPORTANTE: nao existe policy de INSERT aqui, de proposito.
-- A gravacao dos eventos deve vir do SITE DO PORTFOLIO pelo
-- servidor, usando a SERVICE ROLE KEY (que ignora o RLS).
-- Nunca coloque a service role key no navegador nem no
-- repositorio publico: ela da acesso total ao banco.
--
-- Se o site for 100% estatico e precisar gravar direto do
-- navegador, o caminho correto e uma Edge Function que recebe
-- o evento e grava do lado do servidor, e nao uma policy de
-- insert aberta para o papel anon.
-- ============================================================

alter table public.portfolio_events enable row level security;
alter table public.portfolio_leads  enable row level security;

-- Leitura dos eventos para usuario logado
drop policy if exists "painel le eventos" on public.portfolio_events;
create policy "painel le eventos"
  on public.portfolio_events
  for select
  to authenticated
  using (true);

-- Leitura das mensagens para usuario logado
drop policy if exists "painel le leads" on public.portfolio_leads;
create policy "painel le leads"
  on public.portfolio_leads
  for select
  to authenticated
  using (true);


-- ============================================================
-- 4. CONFERENCIA
-- Rode isto depois para confirmar que ficou tudo certo.
-- Deve aparecer rowsecurity = true nas duas tabelas,
-- e duas policies de SELECT para authenticated.
-- ============================================================

-- select tablename, rowsecurity
--   from pg_tables
--  where schemaname = 'public'
--    and tablename in ('portfolio_events', 'portfolio_leads');

-- select tablename, policyname, cmd, roles
--   from pg_policies
--  where schemaname = 'public'
--    and tablename in ('portfolio_events', 'portfolio_leads');


-- ============================================================
-- 5. DADOS DE TESTE (opcional)
-- Descomente e rode se quiser ver o painel com numeros antes
-- de ligar o site de verdade. Apague depois com o delete
-- que esta no fim deste bloco.
-- ============================================================

-- insert into public.portfolio_events (event_type, event_name, session_id, page_path, metadata, created_at) values
--   ('page_view',    'home',              'sessao-a', '/',        '{}'::jsonb,                              now() - interval '1 day'),
--   ('page_view',    'home',              'sessao-b', '/',        '{}'::jsonb,                              now() - interval '2 day'),
--   ('page_view',    'sobre',             'sessao-a', '/sobre',   '{}'::jsonb,                              now() - interval '2 day'),
--   ('button_click', 'contact_whatsapp',  'sessao-a', '/',        '{}'::jsonb,                              now() - interval '1 day'),
--   ('button_click', 'contact_email',     'sessao-b', '/',        '{}'::jsonb,                              now() - interval '3 day'),
--   ('button_click', 'ver_portfolio',     'sessao-b', '/',        '{}'::jsonb,                              now() - interval '3 day'),
--   ('video_view',   'dQw4w9WgXcQ',       'sessao-a', '/',        '{"title":"Video de exemplo"}'::jsonb,    now() - interval '1 day');

-- insert into public.portfolio_leads (name, email, phone, brand, budget, message, source, created_at) values
--   ('Maria Teste', 'maria@exemplo.com', '47999998888', 'Marca Exemplo', 'Ate 5 mil', 'Gostaria de um orcamento.', 'contact', now() - interval '1 day'),
--   ('Joao Teste',  'joao@exemplo.com',  null,          null,            null,        'Vi seu trabalho e adorei.', 'popup',   now() - interval '4 day');

-- Para limpar os dados de teste depois:
-- delete from public.portfolio_events where session_id in ('sessao-a', 'sessao-b');
-- delete from public.portfolio_leads  where email in ('maria@exemplo.com', 'joao@exemplo.com');

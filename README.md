# Painel do portfolio

Painel administrativo com login, feito em HTML, CSS e JavaScript puro.
Sem framework, sem build, sem node. O Supabase entra por CDN.

## Arquivos

| Arquivo | O que e |
|---|---|
| `login.html` | Tela de login e recuperacao de senha |
| `painel.html` | Painel protegido, com menu lateral e duas abas |
| `js/auth.js` | Credenciais, cliente Supabase e o objeto `window.Auth` |
| `setup.sql` | Tabelas e permissoes para rodar no Supabase |

---

## Os 6 passos

### 1. Criar as tabelas
No Supabase, abra **SQL Editor**, clique em **New query**, cole o conteudo de
`setup.sql` inteiro e clique em **Run**. Isso cria as duas tabelas, liga o Row
Level Security e libera a leitura para quem estiver logado.

### 2. Criar o seu usuario
No Supabase, va em **Authentication > Users > Add user > Create new user**.
Preencha e-mail e senha e marque **Auto Confirm User**. Sem essa marcacao o
login falha com "E-mail nao confirmado".

### 3. Testar no seu computador
Abrir o arquivo com dois cliques nao funciona: o navegador bloqueia o
`file://` na hora de falar com o Supabase. Suba um servidor local na pasta do
projeto:

```
python -m http.server 8000
```

Depois abra `http://localhost:8000/login.html` no navegador.
Se preferir, a extensao **Live Server** do VS Code faz o mesmo.

### 4. Liberar o endereco no Supabase
Em **Authentication > URL Configuration**, adicione em **Redirect URLs** os
enderecos que voce vai usar:

```
http://localhost:8000/login.html
https://avanessamosca.github.io/login.html
```

Isso e o que faz o link de recuperacao de senha voltar para o lugar certo.

### 5. Publicar no GitHub Pages
Este repositorio tem o nome especial `avanessamosca.github.io`, entao o Pages
publica direto na raiz do endereco:

| Pagina | Endereco |
|---|---|
| Balcao do DP | https://avanessamosca.github.io/ |
| Login do painel | https://avanessamosca.github.io/login.html |
| Painel | https://avanessamosca.github.io/painel.html |

Na Vercel funciona igual: **Add New > Project**, escolha o repositorio e
publique. Nao configure nada de build, e um site estatico.

### 6. Gravar os eventos
O painel apenas **le** os dados. Quem grava e o site do portfolio.
Por seguranca, essa gravacao deve sair do servidor com a **service role key**,
ou de uma **Edge Function** do Supabase. Nunca coloque a service role key no
navegador nem neste repositorio: ela da acesso total ao banco.

---

## Sobre a chave que esta no codigo

A chave `anon` dentro de `js/auth.js` e publica por natureza: ela so identifica
o projeto, e aparece no codigo de qualquer site que use Supabase no navegador.
Quem protege os dados e o Row Level Security ligado no passo 1, que so libera
leitura para usuario autenticado. Sem login, a chave nao le nada.

## Se algo nao funcionar

| Sintoma | Causa provavel |
|---|---|
| Login diz "E-mail ou senha incorretos" | Usuario nao existe, ou senha errada |
| Login diz "e-mail nao confirmado" | Faltou marcar **Auto Confirm User** no passo 2 |
| Painel abre vazio, sem erro | As tabelas existem mas ainda nao tem dados |
| Painel mostra erro ao carregar | Faltou rodar o `setup.sql`, ou a policy de SELECT nao foi criada |
| Volta sozinho para o login | Sessao expirada, basta entrar de novo |
| Nada acontece ao abrir o arquivo | Faltou o servidor local do passo 3 |

## Detalhe tecnico: a paginacao

O Supabase devolve no maximo 1000 linhas por consulta e ignora, sem avisar, um
limite maior. Como a tabela de eventos cresce rapido, `painel.html` usa a
funcao `buscarTudo()`, que le em blocos de 1000 com `.range()` ate receber um
bloco menor que 1000. Sem isso os numeros apareceriam menores que a realidade.

As duas tabelas sao lidas uma unica vez ao entrar. Trocar de periodo ou de aba
apenas refiltra o que ja esta na memoria, sem nova consulta ao banco.

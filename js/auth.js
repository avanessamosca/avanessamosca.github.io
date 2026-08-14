/* ============================================================
   auth.js  |  Autenticacao compartilhada do painel
   ------------------------------------------------------------
   Carregue SEMPRE depois do script do Supabase (CDN), porque
   este arquivo usa window.supabase.createClient na hora que roda.

   Expoe dois globais:
     window.sb    -> o cliente Supabase, criado UMA vez so
     window.Auth  -> login, checkAuth, logout, recuperarSenha
   ============================================================ */

/* Credenciais do projeto.
   A chave "anon" e publica por natureza: ela apenas identifica o
   projeto. Quem protege os dados e o Row Level Security ligado no
   banco (veja setup.sql), que so libera leitura para usuario logado. */
const SUPABASE_URL = 'https://dkkbizxdggsujqjubriu.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRra2JpenhkZ2dzdWpxanVicml1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODY3NDI3ODYsImV4cCI6MjEwMjMxODc4Nn0.gDkax3YT0QVbRzQTU5y4OYiqe6jxUIH6kzn6cDXqBO0';

/* Cliente unico, reaproveitado pelas duas paginas. */
const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
window.sb = sb;

window.Auth = {

  /* Entra com e-mail e senha.
     Devolve o usuario, ou lanca erro com mensagem em portugues. */
  async login(email, senha) {
    const { data, error } = await sb.auth.signInWithPassword({
      email: String(email || '').trim(),
      password: senha || ''
    });

    if (error) {
      /* Traduz os erros mais comuns para algo que faca sentido na tela. */
      const bruto = error.message || '';
      if (bruto.includes('Invalid login credentials')) {
        throw new Error('E-mail ou senha incorretos.');
      }
      if (bruto.includes('Email not confirmed')) {
        throw new Error('Este e-mail ainda nao foi confirmado. Verifique sua caixa de entrada.');
      }
      if (bruto.includes('Failed to fetch') || bruto.includes('NetworkError')) {
        throw new Error('Nao foi possivel conectar. Verifique sua internet e tente de novo.');
      }
      throw new Error(bruto || 'Nao foi possivel entrar. Tente novamente.');
    }

    return data.user;
  },

  /* Guarda de rota: roda no topo do painel.
     Sem sessao, manda para o login e devolve null.
     Com sessao, devolve o usuario. */
  async checkAuth() {
    const { data, error } = await sb.auth.getSession();

    if (error || !data || !data.session) {
      window.location.replace('login.html');
      return null;
    }

    return data.session.user;
  },

  /* Encerra a sessao e volta para o login. */
  async logout() {
    try {
      await sb.auth.signOut();
    } catch (e) {
      /* Mesmo se o servidor falhar, tiramos a pessoa da tela protegida. */
      console.warn('Falha ao encerrar sessao no servidor:', e);
    }
    window.location.replace('login.html');
  },

  /* Envia o e-mail de redefinicao de senha. */
  async recuperarSenha(email) {
    const alvo = String(email || '').trim();
    if (!alvo) throw new Error('Informe o e-mail cadastrado.');

    const { error } = await sb.auth.resetPasswordForEmail(alvo, {
      redirectTo: window.location.origin + window.location.pathname.replace(/[^/]*$/, 'login.html')
    });

    if (error) throw new Error(error.message || 'Nao foi possivel enviar o e-mail agora.');
    return true;
  }

};

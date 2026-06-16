import { useState } from 'react'
import { KeyRound, LogIn, UserPlus } from 'lucide-react'
import { supabaseApi, supabaseConfig, type SupabaseSession } from './lib/supabase'

type Mode = 'login' | 'register' | 'recover'

export function AuthPage({ onSession }: { onSession: (session: SupabaseSession) => void }) {
  const [mode, setMode] = useState<Mode>('login')
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [message, setMessage] = useState('')
  const [loading, setLoading] = useState(false)

  const submit = async () => {
    setMessage('')
    if (!email.trim()) return setMessage('Escribe tu correo.')
    if (mode !== 'recover' && password.length < 6) return setMessage('La clave debe tener al menos 6 caracteres.')
    setLoading(true)
    try {
      if (mode === 'login') {
        const session = await supabaseApi.signIn(email, password)
        onSession(session)
      } else if (mode === 'register') {
        await supabaseApi.signUp(email, password)
        setMessage('Registro enviado. Revisa tu correo si Supabase pide confirmacion.')
        setMode('login')
      } else {
        await supabaseApi.recover(email)
        setMessage('Te enviamos el enlace de recuperacion al correo.')
      }
    } catch (error) {
      setMessage(error instanceof Error ? error.message : 'No se pudo completar la solicitud.')
    } finally {
      setLoading(false)
    }
  }

  return (
    <main className="auth-shell">
      <section className="auth-stage">
        <div className="auth-brand auth-brand-centered auth-stage-brand auth-mobile-brand">
          <img className="auth-logo-horizontal" src="/brand/checkbot-horizontal-cutout.png" alt="CheckBot CRM" />
        </div>
        <div className="auth-layout">
          <aside className="auth-visual" aria-hidden="true">
            <div className="auth-visual-orbit" />
            <img className="auth-visual-logo" src="/brand/checkbot-horizontal-cutout.png" alt="" />
            <img className="auth-character" src="/brand/checkbot-character-cutout.png" alt="" />
            <div className="auth-visual-card">
              <strong>CheckBot CRM</strong>
              <span>Operación empresarial inteligente</span>
            </div>
          </aside>
          <div className="auth-card">
            <div className="auth-lock"><KeyRound size={24} /></div>
            <p className="brand-tagline">CRM inteligente para empresas modernas.</p>
            <h1>{mode === 'login' ? 'Entrar al CRM' : mode === 'register' ? 'Crear cuenta' : 'Recuperar contraseña'}</h1>
            <p className="auth-copy">Control total de tu empresa desde una sola plataforma.</p>
            {!supabaseConfig.ready && <div className="auth-warning">Falta pegar la publishable key en <strong>.env.local</strong>.</div>}
            <label>Correo<input value={email} onChange={(event) => setEmail(event.target.value)} placeholder="admin@empresa.com" /></label>
            {mode !== 'recover' && <label>Contraseña<input type="password" value={password} onChange={(event) => setPassword(event.target.value)} placeholder="Minimo 6 caracteres" /></label>}
            <button className="primary-button auth-submit" onClick={submit} disabled={loading || !supabaseConfig.ready}>
              {mode === 'login' ? <LogIn size={18} /> : mode === 'register' ? <UserPlus size={18} /> : <KeyRound size={18} />}
              {loading ? 'Procesando...' : mode === 'login' ? 'Entrar' : mode === 'register' ? 'Registrarme' : 'Enviar enlace'}
            </button>
            {message && <span className="form-error">{message}</span>}
            <div className="auth-divider"><span />o continúa con<span /></div>
            <div className="auth-tabs">
              <button onClick={() => setMode('login')}><LogIn size={18} />Login</button>
              <button onClick={() => setMode('register')}><UserPlus size={18} />Registro</button>
              <button onClick={() => setMode('recover')}><KeyRound size={18} />Recuperar</button>
            </div>
          </div>
        </div>
      </section>
    </main>
  )
}

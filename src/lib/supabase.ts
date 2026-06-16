const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL as string | undefined
const SUPABASE_ANON_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined

export type SupabaseSession = {
  access_token: string
  refresh_token?: string
  expires_at?: number
  user?: {
    id: string
    email?: string
  }
}

const sessionKey = 'checkbot.supabase.session'

export const supabaseConfig = {
  url: SUPABASE_URL ?? '',
  anonKey: SUPABASE_ANON_KEY ?? '',
  ready: Boolean(SUPABASE_URL && SUPABASE_ANON_KEY),
}

export function getStoredSession(): SupabaseSession | null {
  const raw = localStorage.getItem(sessionKey)
  if (!raw) return null
  try {
    return JSON.parse(raw) as SupabaseSession
  } catch {
    localStorage.removeItem(sessionKey)
    return null
  }
}

export function storeSession(session: SupabaseSession | null) {
  if (!session) {
    localStorage.removeItem(sessionKey)
    return
  }
  localStorage.setItem(sessionKey, JSON.stringify(session))
}

function assertConfig() {
  if (!supabaseConfig.ready) {
    throw new Error('Falta configurar VITE_SUPABASE_ANON_KEY en .env.local.')
  }
}

async function request(path: string, options: RequestInit = {}, session?: SupabaseSession | null, json = true) {
  assertConfig()
  const headers = new Headers(options.headers)
  headers.set('apikey', supabaseConfig.anonKey)
  if (json) headers.set('Content-Type', 'application/json')
  if (session?.access_token) headers.set('Authorization', `Bearer ${session.access_token}`)
  const response = await fetch(`${supabaseConfig.url}${path}`, { ...options, headers })
  const text = await response.text()
  let payload: any = null
  if (text) {
    try {
      payload = JSON.parse(text)
    } catch {
      payload = { message: text }
    }
  }
  if (!response.ok) {
    throw new Error(payload?.msg || payload?.message || payload?.error_description || 'Supabase rechazo la solicitud.')
  }
  return payload
}

async function rest<T>(table: string, query = 'select=*', session?: SupabaseSession | null): Promise<T[]> {
  return request(`/rest/v1/${table}?${query}`, { method: 'GET' }, session)
}

async function insert<T>(table: string, data: Record<string, unknown>, session?: SupabaseSession | null): Promise<T> {
  const rows = await request(`/rest/v1/${table}`, {
    method: 'POST',
    headers: { Prefer: 'return=representation' },
    body: JSON.stringify(data),
  }, session)
  return rows[0] as T
}

async function patch<T>(table: string, id: string, data: Record<string, unknown>, session?: SupabaseSession | null): Promise<T> {
  const rows = await request(`/rest/v1/${table}?id=eq.${id}`, {
    method: 'PATCH',
    headers: { Prefer: 'return=representation' },
    body: JSON.stringify(data),
  }, session)
  return rows[0] as T
}

async function rpc<T>(name: string, data: Record<string, unknown>, session?: SupabaseSession | null): Promise<T> {
  return request(`/rest/v1/rpc/${name}`, {
    method: 'POST',
    body: JSON.stringify(data),
  }, session)
}

async function uploadObject(bucket: string, path: string, file: File, session?: SupabaseSession | null) {
  return request(`/storage/v1/object/${bucket}/${path}`, {
    method: 'POST',
    headers: {
      'Content-Type': file.type || 'application/octet-stream',
      'x-upsert': 'true',
    },
    body: file,
  }, session, false)
}

export const supabaseApi = {
  async getUser(session: SupabaseSession | null) {
    if (!session?.access_token) return null
    const user = await request('/auth/v1/user', { method: 'GET' }, session)
    return user?.id ? user : null
  },
  async restoreSession(session: SupabaseSession | null) {
    if (!session?.access_token) return null
    const user = await this.getUser(session)
    if (!user?.id) {
      storeSession(null)
      return null
    }
    const restored = { ...session, user: { id: user.id, email: user.email } }
    storeSession(restored)
    return restored
  },
  async signIn(email: string, password: string) {
    const session = await request('/auth/v1/token?grant_type=password', {
      method: 'POST',
      body: JSON.stringify({ email, password }),
    })
    storeSession(session)
    return session as SupabaseSession
  },
  async signUp(email: string, password: string) {
    return request('/auth/v1/signup', {
      method: 'POST',
      body: JSON.stringify({ email, password }),
    })
  },
  async recover(email: string) {
    return request('/auth/v1/recover', {
      method: 'POST',
      body: JSON.stringify({ email }),
    })
  },
  async signOut(session: SupabaseSession | null) {
    if (session?.access_token) {
      await request('/auth/v1/logout', { method: 'POST' }, session)
    }
    storeSession(null)
  },
  async getProfile(session: SupabaseSession | null) {
    if (!session?.user?.id) return null
    const rows = await rest<any>('users', `select=*&auth_user_id=eq.${session.user.id}&limit=1`, session)
    return rows[0] ?? null
  },
  list: rest,
  insert,
  patch,
  rpc,
  uploadObject,
}

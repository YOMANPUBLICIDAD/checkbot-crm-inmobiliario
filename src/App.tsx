import { useEffect, useMemo, useState } from 'react'
import {
  AlertTriangle, BadgeDollarSign, BarChart3, Bell, Bot, Building2, CalendarClock,
  CheckCircle2, ClipboardCheck, CreditCard, FileCheck2, FileText, HandCoins, Home,
  Landmark, LayoutDashboard, ListChecks, Menu, ReceiptText, Search, ShieldCheck,
  LogOut, Sparkles, TrendingUp, Users, WalletCards, X,
} from 'lucide-react'
import {
  stages, type Alert, type Client, type Contract, type Invoice, type Payment, type Project,
  type Prospect, type Reminder, type Reservation, type Seller, type Unit,
} from './types'
import { AuthPage } from './AuthPage'
import { getStoredSession, storeSession, supabaseApi, supabaseConfig, type SupabaseSession } from './lib/supabase'
import { mapDb, toDb } from './lib/supabase-mappers'
import './styles.css'

type SectionId =
  | 'dashboard' | 'clientes' | 'prospectos' | 'embudo' | 'checkbot-crm'
  | 'proyectos' | 'etapas-proyectos' | 'unidades' | 'disponibilidad'
  | 'reservas' | 'contratos' | 'contrato-digital' | 'facturacion'
  | 'cobranza' | 'pagos' | 'recordatorios' | 'estado-cuenta' | 'alertas'
  | 'comisiones' | 'vendedores' | 'brokers' | 'supervisores' | 'automatizaciones' | 'configuracion'

type NavItem = { id: SectionId; label: string; group: string; icon: typeof LayoutDashboard }
type FormState = Record<string, string>
type ProjectStageRow = { id: string; project_id: string; name: string; progress_percent: number; status: string }
type DocumentRow = { id: string; contract_id: string; name: string; type: string; storage_bucket: string; storage_path: string; status: string; created_at: string }
type CommissionRow = { id: string; contract_id: string; seller_id: string | null; broker_id: string | null; supervisor_id: string | null; base_amount: number; rate: number; amount: number; status: string }
type RoleRow = { id: string; name: string; permissions: Record<string, unknown> }
type ProfileRow = { id: string; company_id: string; role_id: string | null; full_name: string; position: string | null }
type AutomationRuleRow = { id: string; key: string; name: string; description: string | null; is_active: boolean; cadence: string; last_run_at: string | null; next_run_at: string | null }
type AutomationRunRow = { id: string; rule_key: string; status: string; started_at: string; finished_at: string | null; summary: Record<string, unknown>; error_message: string | null }
type AutomationLogRow = { id: string; run_id: string | null; rule_key: string; level: string; message: string; context: Record<string, unknown>; created_at: string }

const navItems: NavItem[] = [
  { id: 'dashboard', label: 'Master Ejecutivo', group: 'Principal', icon: LayoutDashboard },
  { id: 'clientes', label: 'Clientes', group: 'Comercial', icon: Users },
  { id: 'prospectos', label: 'Prospectos', group: 'Comercial', icon: TrendingUp },
  { id: 'embudo', label: 'Embudo de ventas', group: 'Comercial', icon: BarChart3 },
  { id: 'checkbot-crm', label: 'Checkbot CRM', group: 'Marketing', icon: Bot },
  { id: 'proyectos', label: 'Proyectos', group: 'Inmobiliaria', icon: Building2 },
  { id: 'etapas-proyectos', label: 'Etapas de proyectos', group: 'Inmobiliaria', icon: ListChecks },
  { id: 'unidades', label: 'Unidades', group: 'Inmobiliaria', icon: Building2 },
  { id: 'disponibilidad', label: 'Disponibilidad', group: 'Inmobiliaria', icon: Home },
  { id: 'reservas', label: 'Reservas', group: 'Inmobiliaria', icon: ClipboardCheck },
  { id: 'contratos', label: 'Contratos', group: 'Inmobiliaria', icon: FileCheck2 },
  { id: 'contrato-digital', label: 'Contrato digital', group: 'Inmobiliaria', icon: FileText },
  { id: 'facturacion', label: 'Facturacion', group: 'Facturacion y cobros', icon: ReceiptText },
  { id: 'cobranza', label: 'Cobranza', group: 'Facturacion y cobros', icon: HandCoins },
  { id: 'pagos', label: 'Pagos', group: 'Facturacion y cobros', icon: CreditCard },
  { id: 'recordatorios', label: 'Recordatorios', group: 'Facturacion y cobros', icon: CalendarClock },
  { id: 'estado-cuenta', label: 'Estado de cuenta', group: 'Facturacion y cobros', icon: FileText },
  { id: 'alertas', label: 'Alertas', group: 'Facturacion y cobros', icon: Bell },
  { id: 'comisiones', label: 'Comisiones', group: 'Administracion', icon: BadgeDollarSign },
  { id: 'vendedores', label: 'Vendedores', group: 'Administracion', icon: Users },
  { id: 'brokers', label: 'Brokers', group: 'Administracion', icon: Landmark },
  { id: 'supervisores', label: 'Supervisores', group: 'Administracion', icon: ShieldCheck },
  { id: 'automatizaciones', label: 'Automatizaciones', group: 'Administracion', icon: Sparkles },
  { id: 'configuracion', label: 'Roles y permisos', group: 'Administracion', icon: ShieldCheck },
]

const money = (value: number) => new Intl.NumberFormat('es-DO', { style: 'currency', currency: 'DOP', maximumFractionDigits: 0 }).format(value)
const required = (data: FormState, fields: string[]) => fields.filter((field) => !data[field]?.trim())
const projectStatusInputToDb = (value: string) => {
  const next = value.toLowerCase()
  if (next.includes('preventa') || next.includes('presale')) return 'presale'
  if (next.includes('constru') || next.includes('construction')) return 'construction'
  if (next.includes('entrega') || next.includes('delivery')) return 'delivery'
  if (next.includes('cerr') || next.includes('closed')) return 'closed'
  return 'planning'
}
const unitStatusInputToDb = (value: string) => {
  const next = value.toLowerCase()
  if (next.includes('reserv') || next.includes('reserved')) return 'reserved'
  if (next.includes('contrato') || next.includes('contract')) return 'in_contract'
  if (next.includes('vend') || next.includes('sold')) return 'sold'
  if (next.includes('entreg') || next.includes('delivered')) return 'delivered'
  return 'available'
}
const reservationStatusInputToDb = (value: string) => {
  const next = value.toLowerCase()
  if (next.includes('venc') || next.includes('expired')) return 'expired'
  if (next.includes('convert') || next.includes('converted')) return 'converted'
  if (next.includes('cancel') || next.includes('refunded')) return 'cancelled'
  return 'active'
}

function App() {
  const [session, setSession] = useState<SupabaseSession | null>(() => getStoredSession())
  const [checkingAuth, setCheckingAuth] = useState(true)
  const [companyId, setCompanyId] = useState('')
  const [loadingData, setLoadingData] = useState(false)
  const [syncError, setSyncError] = useState('')
  const [active, setActive] = useState<SectionId>('dashboard')
  const [sidebarOpen, setSidebarOpen] = useState(false)
  const [clients, setClients] = useState<Client[]>([])
  const [prospects, setProspects] = useState<Prospect[]>([])
  const [projects, setProjects] = useState<Project[]>([])
  const [units, setUnits] = useState<Unit[]>([])
  const [reservations, setReservations] = useState<Reservation[]>([])
  const [contracts, setContracts] = useState<Contract[]>([])
  const [invoices, setInvoices] = useState<Invoice[]>([])
  const [payments, setPayments] = useState<Payment[]>([])
  const [sellers, setSellers] = useState<Seller[]>([])
  const [reminders, setReminders] = useState<Reminder[]>([])
  const [alerts, setAlerts] = useState<Alert[]>([])
  const [projectStages, setProjectStages] = useState<ProjectStageRow[]>([])
  const [documents, setDocuments] = useState<DocumentRow[]>([])
  const [commissions, setCommissions] = useState<CommissionRow[]>([])
  const [roles, setRoles] = useState<RoleRow[]>([])
  const [automationRules, setAutomationRules] = useState<AutomationRuleRow[]>([])
  const [automationRuns, setAutomationRuns] = useState<AutomationRunRow[]>([])
  const [automationLogs, setAutomationLogs] = useState<AutomationLogRow[]>([])
  const [automationMessage, setAutomationMessage] = useState('Pendiente')
  const [automationRunningKey, setAutomationRunningKey] = useState('')
  const [profile, setProfile] = useState<ProfileRow | null>(null)
  const [selectedUnitId, setSelectedUnitId] = useState('')
  const [selectedContractId, setSelectedContractId] = useState('')
  const [selectedDigitalContractId, setSelectedDigitalContractId] = useState('')

  const loadSupabaseData = async (currentSession = session) => {
    if (!currentSession || !supabaseConfig.ready) return
    setLoadingData(true)
    setSyncError('')
    try {
      const profile = await supabaseApi.getProfile(currentSession)
      if (!profile?.company_id) throw new Error('Tu usuario no tiene empresa asignada en Supabase.')
      const nextCompanyId = profile.company_id
      setProfile(profile)
      setCompanyId(nextCompanyId)
      const query = `select=*&company_id=eq.${nextCompanyId}&order=created_at.desc`
      const [clientRows, prospectRows, userRows, projectRows, stageRows, unitRows, reservationRows, contractRows, invoiceRows, paymentRows, commissionRows, reminderRows, alertRows, documentRows, roleRows, automationRuleRows, automationRunRows, automationLogRows] = await Promise.all([
        supabaseApi.list<any>('clients', `select=*&company_id=eq.${nextCompanyId}&is_active=eq.true&order=created_at.desc`, currentSession),
        supabaseApi.list<any>('clients', `select=*&company_id=eq.${nextCompanyId}&type=eq.prospect&is_active=eq.true&order=created_at.desc`, currentSession),
        supabaseApi.list<any>('users', query, currentSession),
        supabaseApi.list<any>('projects', `select=*&company_id=eq.${nextCompanyId}&status=neq.closed&order=created_at.desc`, currentSession),
        supabaseApi.list<any>('project_stages', query, currentSession),
        supabaseApi.list<any>('units', query, currentSession),
        supabaseApi.list<any>('reservations', query, currentSession),
        supabaseApi.list<any>('contracts', query, currentSession),
        supabaseApi.list<any>('invoices', query, currentSession),
        supabaseApi.list<any>('payments', query, currentSession),
        supabaseApi.list<any>('commissions', query, currentSession),
        supabaseApi.list<any>('reminders', query, currentSession),
        supabaseApi.list<any>('alerts', `select=*&company_id=eq.${nextCompanyId}&is_resolved=eq.false&order=created_at.desc`, currentSession),
        supabaseApi.list<any>('documents', query, currentSession),
        supabaseApi.list<any>('roles', query, currentSession),
        supabaseApi.list<any>('automation_rules', `select=*&company_id=eq.${nextCompanyId}&order=created_at.asc`, currentSession),
        supabaseApi.list<any>('automation_runs', `select=*&company_id=eq.${nextCompanyId}&order=started_at.desc&limit=20`, currentSession),
        supabaseApi.list<any>('automation_logs', `select=*&company_id=eq.${nextCompanyId}&order=created_at.desc&limit=50`, currentSession),
      ])
      setClients(clientRows.filter((row) => row.type !== 'prospect').map(mapDb.client))
      setProspects(prospectRows.map(mapDb.prospect))
      setSellers(userRows.map(mapDb.seller))
      setProjects(projectRows.map(mapDb.project))
      setProjectStages(stageRows.map((row) => ({
        id: row.id,
        project_id: row.project_id,
        name: row.name,
        progress_percent: Number(row.progress_percent ?? 0),
        status: row.status,
      })))
      setUnits(unitRows.map(mapDb.unit))
      setReservations(reservationRows.map(mapDb.reservation))
      setContracts(contractRows.map(mapDb.contract))
      setInvoices(invoiceRows.map(mapDb.invoice))
      setPayments(paymentRows.map(mapDb.payment))
      setCommissions(commissionRows.map((row) => ({
        id: row.id,
        contract_id: row.contract_id,
        seller_id: row.seller_id,
        broker_id: row.broker_id,
        supervisor_id: row.supervisor_id,
        base_amount: Number(row.base_amount ?? 0),
        rate: Number(row.rate ?? 0),
        amount: Number(row.amount ?? 0),
        status: row.status,
      })))
      setReminders(reminderRows.map(mapDb.reminder))
      setAlerts(alertRows.map(mapDb.alert))
      setDocuments(documentRows.map((row) => ({
        id: row.id,
        contract_id: row.contract_id,
        name: row.name,
        type: row.type,
        storage_bucket: row.storage_bucket,
        storage_path: row.storage_path,
        status: row.status,
        created_at: row.created_at,
      })))
      setRoles(roleRows.map((row) => ({ id: row.id, name: row.name, permissions: row.permissions ?? {} })))
      setAutomationRules(automationRuleRows.map((row) => ({
        id: row.id,
        key: row.key,
        name: row.name,
        description: row.description,
        is_active: Boolean(row.is_active),
        cadence: row.cadence,
        last_run_at: row.last_run_at,
        next_run_at: row.next_run_at,
      })))
      setAutomationRuns(automationRunRows.map((row) => ({
        id: row.id,
        rule_key: row.rule_key,
        status: row.status,
        started_at: row.started_at,
        finished_at: row.finished_at,
        summary: row.summary ?? {},
        error_message: row.error_message,
      })))
      setAutomationLogs(automationLogRows.map((row) => ({
        id: row.id,
        run_id: row.run_id,
        rule_key: row.rule_key,
        level: row.level,
        message: row.message,
        context: row.context ?? {},
        created_at: row.created_at,
      })))
    } catch (error) {
      setSyncError(error instanceof Error ? error.message : 'No se pudo sincronizar con Supabase.')
    } finally {
      setLoadingData(false)
    }
  }

  useEffect(() => {
    const verifySession = async () => {
      if (!supabaseConfig.ready) {
        storeSession(null)
        setSession(null)
        setCheckingAuth(false)
        return
      }
      const storedSession = getStoredSession()
      if (!storedSession) {
        setCheckingAuth(false)
        return
      }
      try {
        const restored = await supabaseApi.restoreSession(storedSession)
        setSession(restored)
        if (restored) await loadSupabaseData(restored)
      } catch {
        storeSession(null)
        setSession(null)
      } finally {
        setCheckingAuth(false)
      }
    }
    verifySession()
  }, [])

  const grouped = useMemo(() => navItems.reduce<Record<string, NavItem[]>>((acc, item) => {
    acc[item.group] = [...(acc[item.group] ?? []), item]
    return acc
  }, {}), [])
  const activeItem = navItems.find((item) => item.id === active) ?? navItems[0]

  const names = {
    client: (id: string) => clients.find((c) => c.id === id)?.name ?? 'Sin cliente',
    seller: (id: string) => sellers.find((s) => s.id === id)?.name ?? 'Sin vendedor',
    project: (id: string) => projects.find((p) => p.id === id)?.name ?? 'Sin proyecto',
    unit: (id: string) => units.find((u) => u.id === id)?.code ?? 'Sin unidad',
  }

  const totals = useMemo(() => {
    const totalPaid = payments.reduce((sum, payment) => sum + payment.amount, 0)
    const totalBilled = invoices.reduce((sum, invoice) => sum + invoice.total, 0)
    const overdue = invoices.filter((invoice) => invoice.status === 'Vencida')
    const mora = overdue.reduce((sum, invoice) => sum + Math.round(invoice.total * 0.03), 0)
    const balance = invoices.reduce((sum, invoice) => sum + invoice.total - invoice.paid, 0) + mora
    const commissionTotal = commissions.reduce((sum, commission) => sum + commission.amount, 0)
    return { totalPaid, totalBilled, mora, balance, commissions: commissionTotal }
  }, [commissions, invoices, payments])

  const currentRoleName = useMemo(() => {
    const role = roles.find((item) => item.id === profile?.role_id)?.name || profile?.position || ''
    return role.toLowerCase()
  }, [profile, roles])

  const isAdmin = () => currentRoleName.includes('admin') || currentRoleName.includes('gerencia')
  const isSupervisor = () => currentRoleName.includes('supervisor')
  const isSeller = () => currentRoleName.includes('vendedor')
  const isBroker = () => currentRoleName.includes('broker')

  const canAccess = (section: SectionId) => {
    if (isAdmin() || isSupervisor()) return true
    if (isBroker()) return ['dashboard', 'clientes', 'prospectos', 'embudo', 'proyectos', 'unidades', 'disponibilidad', 'reservas', 'contratos', 'contrato-digital', 'comisiones'].includes(section)
    if (isSeller()) return ['dashboard', 'clientes', 'prospectos', 'embudo', 'proyectos', 'unidades', 'disponibilidad', 'reservas', 'contratos', 'contrato-digital', 'comisiones'].includes(section)
    return !['configuracion'].includes(section)
  }

  const requireWrite = () => Boolean(session && supabaseConfig.ready)
  const nextNumber = (table: string, column: string, prefix: string) => {
    if (!companyId) throw new Error('No hay empresa activa para numerar registros.')
    return supabaseApi.rpc<string>('next_company_number', {
      p_company_id: companyId,
      p_table_name: table,
      p_column_name: column,
      p_prefix: prefix,
    }, session)
  }
  const canDelete = () => isAdmin()
  const canApprove = () => isAdmin() || isSupervisor()
  const canManageMasterData = () => isAdmin()
  const ownsClient = (clientId: string) => {
    if (isAdmin() || isSupervisor()) return true
    return clients.find((client) => client.id === clientId)?.sellerId === profile?.id
  }
  const ownsReservation = (reservation: Reservation) => {
    if (isAdmin() || isSupervisor()) return true
    return reservation.sellerId === profile?.id
  }
  const ownsContract = (contract: Contract) => {
    if (isAdmin() || isSupervisor()) return true
    return contract.sellerId === profile?.id
  }

  const availableUnits = useMemo(() => units.filter((item) => item.status === 'Disponible'), [units])
  const activeContracts = useMemo(() => contracts.filter((item) => item.status === 'Activo' || item.status === 'Borrador'), [contracts])

  const runSafely = async (action: () => Promise<void>, fallback = 'No se pudo completar la accion.') => {
    setSyncError('')
    try {
      await action()
    } catch (error) {
      setSyncError(error instanceof Error ? error.message : fallback)
    }
  }

  useEffect(() => {
    if (availableUnits.length === 1) {
      setSelectedUnitId(availableUnits[0].id)
    } else if (!availableUnits.some((unit) => unit.id === selectedUnitId)) {
      setSelectedUnitId('')
    }
  }, [availableUnits, selectedUnitId])

  useEffect(() => {
    if (activeContracts.length === 1) {
      setSelectedContractId(activeContracts[0].id)
    } else if (!activeContracts.some((contract) => contract.id === selectedContractId)) {
      setSelectedContractId('')
    }
  }, [activeContracts, selectedContractId])

  const createReservationFromClient = async (clientId: string) => {
    await runSafely(async () => {
      if (!requireWrite() || !ownsClient(clientId)) return
      const unitId = selectedUnitId || (availableUnits.length === 1 ? availableUnits[0].id : '')
      if (!unitId) throw new Error('Selecciona una unidad disponible antes de reservar.')
      await supabaseApi.rpc('create_reservation_safe', {
        p_client_id: clientId,
        p_unit_id: unitId,
        p_amount: 150000,
        p_expires_at: '2026-06-30',
      }, session)
      await loadSupabaseData(session)
      setActive('reservas')
    })
  }

  const convertReservationToContract = async (reservationId: string) => {
    await runSafely(async () => {
      const reservation = reservations.find((item) => item.id === reservationId)
      const unit = units.find((item) => item.id === reservation?.unitId)
      if (!reservation || !unit || !requireWrite() || !ownsReservation(reservation)) return
      await supabaseApi.rpc('convert_reservation_full_safe', {
        p_reservation_id: reservationId,
        p_initial_rate: 0.2,
        p_installment_count: 24,
      }, session)
      await loadSupabaseData(session)
      setActive('contratos')
    })
  }

  const generatePaymentPlan = async (contractId: string) => {
    const contract = contracts.find((item) => item.id === contractId)
    if (!contract || !requireWrite() || !ownsContract(contract)) return
    setSyncError('El plan de pago se genera automaticamente al convertir una reserva en contrato.')
    setActive('facturacion')
  }

  const registerPayment = async (invoiceId: string, amount?: number) => {
    await runSafely(async () => {
      const invoice = invoices.find((item) => item.id === invoiceId)
      if (!invoice) return
      const paymentAmount = Math.min(amount ?? invoice.total - invoice.paid, invoice.total - invoice.paid)
      if (!requireWrite() || !ownsClient(invoice.clientId)) return
      if (paymentAmount <= 0) throw new Error('La factura no tiene balance pendiente.')
      await supabaseApi.rpc('register_payment_safe', {
        p_invoice_id: invoiceId,
        p_amount: paymentAmount,
        p_reference: 'Transferencia',
      }, session)
      await loadSupabaseData(session)
      setActive('estado-cuenta')
    })
  }

  const createClient = async (form: FormState) => {
    await runSafely(async () => {
      if (!requireWrite()) return
      const code = await nextNumber('clients', 'code', 'CLI')
      const client: Client = { id: code, code, name: form.name, type: 'Comprador', phone: form.phone, sellerId: profile?.id ?? '' }
      const row = await supabaseApi.insert<any>('clients', toDb.client(client, companyId), session)
      setClients([mapDb.client(row), ...clients])
    })
  }

  const updateClient = async (client: Client, form?: FormState) => {
    await runSafely(async () => {
      if (!requireWrite() || !ownsClient(client.id)) return
      const name = form?.name?.trim() || client.name
      const phone = form?.phone?.trim() || client.phone
      if (!name || !phone) throw new Error('Nombre y telefono son obligatorios.')
      await supabaseApi.patch('clients', client.id, { name, phone }, session)
      await loadSupabaseData(session)
    })
  }

  const deleteClient = async (id: string) => {
    if (!requireWrite() || !canDelete()) return
    const hasRelations = reservations.some((item) => item.clientId === id) || contracts.some((item) => item.clientId === id) || invoices.some((item) => item.clientId === id)
    if (hasRelations) {
      await supabaseApi.patch('clients', id, { is_active: false }, session)
    } else {
      await supabaseApi.patch('clients', id, { is_active: false }, session)
    }
    await loadSupabaseData(session)
  }

  const createProject = async (form: FormState) => {
    await runSafely(async () => {
      if (!canManageMasterData() || !requireWrite()) return
      const code = await nextNumber('projects', 'code', 'PROY')
      const project: Project = { id: code, name: form.name.trim(), stage: form.stage || 'Preventa', progress: 0 }
      const row = await supabaseApi.insert<any>('projects', toDb.project(project, companyId), session)
      setProjects([mapDb.project(row), ...projects])
    })
  }

  const updateProject = async (project: Project, form?: FormState) => {
    await runSafely(async () => {
      if (!requireWrite() || !canManageMasterData()) return
      const name = form?.name?.trim() || project.name
      const status = form?.stage?.trim() || project.stage
      await supabaseApi.patch('projects', project.id, { name, status: projectStatusInputToDb(status) }, session)
      await loadSupabaseData(session)
    })
  }

  const deleteProject = async (id: string) => {
    if (!requireWrite() || !canDelete()) return
    await supabaseApi.patch('projects', id, { status: 'closed' }, session)
    await loadSupabaseData(session)
  }

  const createUnit = async (form: FormState) => {
    await runSafely(async () => {
      if (!canManageMasterData() || !requireWrite()) return
      const price = Number(form.price || 0)
      const rooms = Number(form.rooms || 0)
      if (!form.projectId) throw new Error('Selecciona un proyecto para crear la unidad.')
      if (!Number.isFinite(price) || price <= 0) throw new Error('El precio de la unidad debe ser mayor que cero.')
      const code = await nextNumber('units', 'code', 'UNI')
      const unit: Unit = { id: code, code, projectId: form.projectId, type: form.type || 'Apartamento', floor: form.floor || '', rooms: Number.isFinite(rooms) ? rooms : 0, price, status: 'Disponible' }
      const row = await supabaseApi.insert<any>('units', toDb.unit(unit, companyId), session)
      setUnits([mapDb.unit(row), ...units])
    })
  }

  const updateUnit = async (unit: Unit, form?: FormState) => {
    await runSafely(async () => {
      if (!requireWrite() || !canManageMasterData()) return
      const price = Number(form?.price ?? unit.price)
      if (!Number.isFinite(price) || price <= 0) throw new Error('El precio de la unidad debe ser mayor que cero.')
      await supabaseApi.patch('units', unit.id, {
        project_id: form?.projectId || unit.projectId,
        type: form?.type || unit.type,
        floor: form?.floor ?? unit.floor,
        bedrooms: Number(form?.rooms ?? unit.rooms),
        price,
        status: unitStatusInputToDb((form?.status as Unit['status']) || unit.status),
      }, session)
      await loadSupabaseData(session)
    })
  }

  const deleteUnit = async (id: string) => {
    if (!requireWrite() || !canDelete()) return
    await supabaseApi.patch('units', id, { status: 'cancelled' }, session)
    await loadSupabaseData(session)
  }

  const createProspect = async (form: FormState) => {
    await runSafely(async () => {
      if (!requireWrite()) return
      if (!form.projectId) throw new Error('Selecciona un proyecto para el prospecto.')
      const code = await nextNumber('clients', 'code', 'PROS')
      const prospect: Prospect = {
        id: code,
        name: form.name,
        stage: 'Nuevo',
        projectId: form.projectId,
        value: Number(form.value) || 0,
      }
      const row = await supabaseApi.insert<any>('clients', { ...toDb.prospect(prospect, companyId), assigned_user_id: profile?.id || null }, session)
      setProspects([mapDb.prospect(row), ...prospects])
    })
  }

  const updateProspectStage = async (prospect: Prospect, stage: string) => {
    if (!requireWrite()) return
    await supabaseApi.patch('clients', prospect.id, { source: stage }, session)
    await loadSupabaseData(session)
  }

  const deleteProspect = async (id: string) => {
    if (!requireWrite() || !ownsClient(id)) return
    await supabaseApi.patch('clients', id, { is_active: false }, session)
    await loadSupabaseData(session)
  }

  const updateReservation = async (reservation: Reservation, form?: FormState) => {
    await runSafely(async () => {
      if (!requireWrite() || !ownsReservation(reservation)) return
      const amount = Number(form?.amount ?? reservation.amount)
      if (!Number.isFinite(amount) || amount <= 0) throw new Error('El monto de reserva debe ser mayor que cero.')
      await supabaseApi.patch('reservations', reservation.id, {
        amount,
        expires_at: form?.due || reservation.due || null,
        status: reservationStatusInputToDb(form?.status || reservation.status),
      }, session)
      await loadSupabaseData(session)
    })
  }

  const deleteReservation = async (id: string) => {
    if (!requireWrite() || !canDelete()) return
    await supabaseApi.patch('reservations', id, { status: 'cancelled' }, session)
    await loadSupabaseData(session)
  }

  const createCollectionReminder = async (invoiceId?: string) => {
    await runSafely(async () => {
      const pendingInvoices = invoices.filter((invoice) => invoice.total > invoice.paid)
      const invoice = invoiceId ? pendingInvoices.find((item) => item.id === invoiceId) : (pendingInvoices.length === 1 ? pendingInvoices[0] : undefined)
      if (!requireWrite()) return
      if (!invoice) throw new Error('Selecciona una factura especifica antes de crear recordatorio.')
      const row = await supabaseApi.insert<any>('reminders', {
        company_id: companyId,
        client_id: invoice.clientId,
        contract_id: invoice.contractId || null,
        invoice_id: invoice.id,
        assigned_user_id: profile?.id || null,
        title: 'Promesa de pago',
        remind_at: new Date().toISOString(),
        status: 'pending',
      }, session)
      setReminders([mapDb.reminder(row), ...reminders])
    })
  }

  const createCollectionAlert = async () => {
    await runSafely(async () => {
      if (!requireWrite()) return
      const alert: Alert = { id: crypto.randomUUID(), type: 'Mora', detail: 'Seguimiento creado desde cobranza', priority: 'Media' }
      const row = await supabaseApi.insert<any>('alerts', toDb.alert(alert, companyId), session)
      setAlerts([mapDb.alert(row), ...alerts])
    })
  }

  const createInvoice = async (concept: Invoice['concept'], total: number) => {
    await runSafely(async () => {
      if (!requireWrite()) return
      const contract = activeContracts.find((item) => item.id === selectedContractId) || (activeContracts.length === 1 ? activeContracts[0] : undefined)
      if (!contract) throw new Error('Selecciona un contrato especifico antes de crear una factura.')
      if (!ownsContract(contract)) return
      await supabaseApi.rpc('create_invoice_safe', {
        p_contract_id: contract.id,
        p_concept: concept,
        p_total: total,
        p_due_date: '2026-07-01',
      }, session)
      await loadSupabaseData(session)
    })
  }

  const updateProjectStage = async (project: Project) => {
    if (!requireWrite() || !canManageMasterData()) return
    const existing = projectStages.find((stage) => stage.project_id === project.id)
    const nextProgress = Math.min(100, (existing?.progress_percent ?? project.progress) + 5)
    const status = nextProgress >= 100 ? 'completed' : 'in_progress'
    if (existing) {
      await supabaseApi.patch('project_stages', existing.id, {
        progress_percent: nextProgress,
        status,
        completed_at: nextProgress >= 100 ? new Date().toISOString() : null,
      }, session)
    } else {
      await supabaseApi.insert('project_stages', {
        company_id: companyId,
        project_id: project.id,
        name: project.stage,
        description: `Etapa ${project.stage}`,
        sort_order: projectStages.filter((stage) => stage.project_id === project.id).length + 1,
        progress_percent: nextProgress,
        status,
      }, session)
    }
    await loadSupabaseData(session)
  }

  const attachContractPdf = async (contractId: string, file?: File | null) => {
    await runSafely(async () => {
      if (!requireWrite()) return
      const contract = contracts.find((item) => item.id === contractId)
      if (!contract || !ownsContract(contract)) return
      if (!file) throw new Error('Debes adjuntar un PDF real antes de registrar el documento.')
      if (file.type !== 'application/pdf') throw new Error('Solo se permiten documentos PDF.')
      const unit = units.find((item) => item.id === contract.unitId)
      const safeName = file?.name || `${contract.number}.pdf`
      const storagePath = `${companyId}/contracts/${contractId}/${crypto.randomUUID()}-${safeName.replace(/[^a-zA-Z0-9._-]/g, '-')}`
      await supabaseApi.uploadObject('documents', storagePath, file, session)
      const document = await supabaseApi.insert<any>('documents', {
        company_id: companyId,
        client_id: contract.clientId,
        project_id: unit?.projectId || null,
        unit_id: contract.unitId,
        reservation_id: contract.reservationId || null,
        contract_id: contractId,
        uploaded_by: profile?.id || null,
        type: 'contract_pdf',
        name: safeName,
        storage_bucket: 'documents',
        storage_path: storagePath,
        mime_type: file?.type || 'application/pdf',
        size_bytes: file?.size || 0,
        status: 'uploaded',
        metadata: { history: [`PDF adjuntado ${new Date().toISOString()}`] },
      }, session)
      await supabaseApi.patch('contracts', contractId, {
        pdf_document_id: document.id,
        signature_metadata: { history: [`PDF adjuntado: ${safeName}`, ...contract.history] },
      }, session)
      await loadSupabaseData(session)
    })
  }

  const signContract = async (contractId: string) => {
    await runSafely(async () => {
      if (!requireWrite()) return
      const contract = contracts.find((item) => item.id === contractId)
      if (!contract || !ownsContract(contract)) return
      const contractDocument = documents.find((document) => document.contract_id === contractId && document.type === 'contract_pdf' && document.storage_path)
      if (!contract.pdfAttached || !contractDocument) throw new Error('No se puede firmar sin documento PDF registrado en documents y Storage.')
      const history = [`Firma aplicada ${new Date().toLocaleDateString('es-DO')}`, ...contract.history]
      const signedPath = `${companyId}/contracts/${contractId}/signed-${crypto.randomUUID()}.pdf`
      const signedFile = new File([`CheckBot CRM\nAUTOMATIZA - ESCALA - EVOLUCIONA\n\nContrato firmado ${contract.number}\n${history.join('\n')}\n\nGenerado por CheckBot CRM`], `${contract.number}-firmado.pdf`, { type: 'application/pdf' })
      await supabaseApi.uploadObject('documents', signedPath, signedFile, session)
      await supabaseApi.patch('contracts', contractId, {
        is_digitally_signed: true,
        signed_at: new Date().toISOString(),
        status: 'signed',
        signature_metadata: { history },
      }, session)
      await supabaseApi.insert('documents', {
        company_id: companyId,
        client_id: contract.clientId,
        unit_id: contract.unitId,
        contract_id: contractId,
        uploaded_by: profile?.id || null,
        type: 'signed_contract',
        name: `${contract.number} firmado`,
        storage_bucket: 'documents',
        storage_path: signedPath,
        mime_type: 'application/pdf',
        size_bytes: signedFile.size,
        status: 'approved',
        metadata: { history },
      }, session)
      await loadSupabaseData(session)
    })
  }

  const sendReminder = async (id: string) => {
    if (!requireWrite()) return
    await supabaseApi.patch('reminders', id, { status: 'sent' }, session)
    await loadSupabaseData(session)
  }

  const resolveAlert = async (id: string) => {
    if (!requireWrite()) return
    await supabaseApi.patch('alerts', id, {
      is_resolved: true,
      resolved_at: new Date().toISOString(),
      resolved_by: profile?.id || null,
    }, session)
    await loadSupabaseData(session)
  }

  const ensureCommissions = async () => {
    if (!requireWrite()) return
    const missing = contracts.filter((contract) => !commissions.some((commission) => commission.contract_id === contract.id))
    await Promise.all(missing.map((contract) => supabaseApi.rpc('ensure_contract_commission_safe', { p_contract_id: contract.id }, session)))
    await loadSupabaseData(session)
  }

  const executeAutomation = async (ruleKey: string) => {
    if (!requireWrite()) {
      setSyncError('Debes iniciar sesion para ejecutar automatizaciones.')
      return
    }
    setAutomationMessage('Pendiente')
    setAutomationRunningKey(ruleKey)
    setSyncError('')
    try {
      const result = await supabaseApi.rpc<{ status?: string; error?: string }>('run_automation_rule', { p_rule_key: ruleKey }, session)
      if (result?.status === 'error') {
        setAutomationMessage('Error de ejecución')
        setSyncError(result.error || 'La automatizacion termino con error.')
      } else {
        setAutomationMessage('Ejecutada correctamente')
      }
    } catch (error) {
      setAutomationMessage('Error de ejecución')
      setSyncError(error instanceof Error ? error.message : 'No se pudo ejecutar la automatizacion.')
    } finally {
      await loadSupabaseData(session)
      setAutomationRunningKey('')
    }
  }

  const toggleAutomation = async (rule: AutomationRuleRow) => {
    if (!requireWrite()) {
      setSyncError('Debes iniciar sesion para actualizar automatizaciones.')
      return
    }
    try {
      await supabaseApi.patch('automation_rules', rule.id, { is_active: !rule.is_active }, session)
      await loadSupabaseData(session)
    } catch (error) {
      setSyncError(error instanceof Error ? error.message : 'No se pudo actualizar la automatizacion.')
    }
  }

  const updateTeamMember = async (person: Seller) => {
    if (!requireWrite() || !canManageMasterData()) return
    await supabaseApi.patch('users', person.id, { position: person.role }, session)
    await loadSupabaseData(session)
  }

  const deleteTeamMember = async (id: string) => {
    if (!requireWrite() || !canDelete()) return
    await supabaseApi.patch('users', id, { status: 'inactive' }, session)
    await loadSupabaseData(session)
  }

  const signOut = async () => {
    try {
      await supabaseApi.signOut(session)
    } catch {
      storeSession(null)
    }
    storeSession(null)
    setSession(null)
  }

  if (checkingAuth) {
    return <main className="auth-shell"><section className="auth-card"><div className="auth-brand auth-brand-centered"><img className="loader-isotype" src="/brand/checkbot-isotype.png" alt="CheckBot CRM" /><p className="brand-tagline">AUTOMATIZA · ESCALA · EVOLUCIONA</p></div><h1>Verificando sesión</h1><p className="auth-copy">Validando acceso con Supabase Auth...</p></section></main>
  }

  if (!session || !supabaseConfig.ready) {
    return <AuthPage onSession={(nextSession) => { setSession(nextSession); loadSupabaseData(nextSession) }} />
  }

  const visibleGrouped = navItems.filter((item) => canAccess(item.id)).reduce<Record<string, NavItem[]>>((acc, item) => {
    acc[item.group] = [...(acc[item.group] ?? []), item]
    return acc
  }, {})

  const common = { clients, prospects, projects, projectStages, units, reservations, contracts, activeContracts, invoices, payments, sellers, reminders, alerts, documents, commissions, automationRules, automationRuns, automationLogs, names, totals, profile }

  return (
    <div className="app-shell">
      <aside className={`sidebar ${sidebarOpen ? 'is-open' : ''}`}>
        <div className="brand">
          <img className="brand-isotype" src="/brand/checkbot-isotype.png" alt="CheckBot CRM" />
          <div><strong>CheckBot CRM</strong><span>Inmobiliario</span></div>
          <button className="icon-button close-mobile" onClick={() => setSidebarOpen(false)} aria-label="Cerrar menu"><X size={20} /></button>
        </div>
        <nav className="nav">
          {Object.entries(visibleGrouped).map(([group, items]) => (
            <div className="nav-group" key={group}>
              <p>{group}</p>
              {items.map((item) => {
                const Icon = item.icon
                return <button className={`nav-item ${active === item.id ? 'active' : ''}`} key={item.id} onClick={() => { setActive(item.id); setSidebarOpen(false) }}><Icon size={19} /><span>{item.label}</span></button>
              })}
            </div>
          ))}
        </nav>
      </aside>
      <main className="main">
        <header className="topbar">
          <button className="icon-button menu-button" onClick={() => setSidebarOpen(true)} aria-label="Abrir menu"><Menu size={22} /></button>
          <div><p className="eyebrow">Supabase · Junio 2026</p><h1>{activeItem.label}</h1></div>
          <div className="top-actions"><div className="search"><Search size={18} /><input placeholder="Buscar cliente, unidad, factura..." /></div><button className="icon-button"><Bell size={20} /></button><button className="icon-button" onClick={signOut} aria-label="Cerrar sesion"><LogOut size={20} /></button><div className="avatar">{session.user?.email?.slice(0, 2).toUpperCase() ?? 'CB'}</div></div>
        </header>
        <section className="content">
          {loadingData && <div className="sync-banner">Sincronizando con Supabase...</div>}
          {syncError && <div className="sync-banner error">{syncError}</div>}
          {active === 'dashboard' && <Dashboard {...common} />}
          {active === 'clientes' && <Clients clients={clients} sellers={sellers} units={availableUnits} selectedUnitId={selectedUnitId} setSelectedUnitId={setSelectedUnitId} names={names} createClient={createClient} updateClient={updateClient} deleteClient={deleteClient} createReservationFromClient={createReservationFromClient} />}
          {active === 'prospectos' && <Prospects prospects={prospects} projects={projects} createProspect={createProspect} updateProspectStage={updateProspectStage} deleteProspect={deleteProspect} />}
          {active === 'embudo' && <SalesFunnel prospects={prospects} updateProspectStage={updateProspectStage} />}
          {active === 'checkbot-crm' && <CheckbotCrm />}
          {active === 'proyectos' && <Projects projects={projects} createProject={createProject} updateProject={updateProject} deleteProject={deleteProject} units={units} />}
          {active === 'etapas-proyectos' && <ProjectStages projects={projects} projectStages={projectStages} updateProjectStage={updateProjectStage} />}
          {active === 'unidades' && <Units units={units} projects={projects} createUnit={createUnit} updateUnit={updateUnit} deleteUnit={deleteUnit} />}
          {active === 'disponibilidad' && <Availability units={units} projects={projects} createUnit={createUnit} updateUnit={updateUnit} deleteUnit={deleteUnit} />}
          {active === 'reservas' && <Reservations {...common} selectedUnitId={selectedUnitId} setSelectedUnitId={setSelectedUnitId} convertReservationToContract={convertReservationToContract} updateReservation={updateReservation} deleteReservation={deleteReservation} />}
          {active === 'contratos' && <Contracts {...common} generatePaymentPlan={generatePaymentPlan} />}
          {active === 'contrato-digital' && <DigitalContract contracts={contracts} documents={documents} selectedContractId={selectedDigitalContractId} setSelectedContractId={setSelectedDigitalContractId} attachContractPdf={attachContractPdf} signContract={signContract} />}
          {active === 'facturacion' && <Invoices {...common} selectedContractId={selectedContractId} setSelectedContractId={setSelectedContractId} createInvoice={createInvoice} />}
          {active === 'cobranza' && <Collections {...common} createCollectionReminder={createCollectionReminder} createCollectionAlert={createCollectionAlert} />}
          {active === 'pagos' && <Payments {...common} registerPayment={registerPayment} />}
          {active === 'recordatorios' && <Reminders reminders={reminders} clients={clients} sendReminder={sendReminder} />}
          {active === 'estado-cuenta' && <AccountStatement {...common} />}
          {active === 'alertas' && <Alerts alerts={alerts} resolveAlert={resolveAlert} />}
          {active === 'comisiones' && <Commissions {...common} ensureCommissions={ensureCommissions} />}
          {active === 'vendedores' && <People people={sellers.filter((s) => s.role === 'Vendedor')} updateTeamMember={updateTeamMember} deleteTeamMember={deleteTeamMember} title="Vendedores" />}
          {active === 'brokers' && <People people={sellers.filter((s) => s.role === 'Broker')} updateTeamMember={updateTeamMember} deleteTeamMember={deleteTeamMember} title="Brokers" />}
          {active === 'supervisores' && <People people={sellers.filter((s) => s.role === 'Supervisor')} updateTeamMember={updateTeamMember} deleteTeamMember={deleteTeamMember} title="Supervisores" />}
          {active === 'automatizaciones' && <Automations rules={automationRules} runs={automationRuns} logs={automationLogs} message={automationMessage} runningKey={automationRunningKey} executeAutomation={executeAutomation} toggleAutomation={toggleAutomation} />}
          {active === 'configuracion' && <SettingsPage roles={roles} profile={profile} />}
        </section>
      </main>
      <button className="assistant-button"><Bot size={22} />CHECKBOT IA</button>
    </div>
  )
}

function PageIntro({ title, text, action, onAction }: { title: string; text: string; action?: string; onAction?: () => void }) {
  return <div className="page-intro"><div><p className="eyebrow">CHECKBOT Inmobiliario</p><h2>{title}</h2><p>{text}</p></div>{action && <button className="primary-button" onClick={onAction}>{action}</button>}</div>
}

function Dashboard({ units, contracts, invoices, payments, totals, commissions, profile }: any) {
  const reservedSales = contracts.reduce((sum: number, contract: Contract) => sum + contract.price, 0)
  const available = units.filter((u: Unit) => u.status === 'Disponible').length
  return <>
    <div className="dashboard-brand-intro">
      <PageIntro title={`Hola, ${profile?.full_name ?? 'usuario'}`} text="Metricas sincronizadas con Supabase para el flujo inmobiliario." />
      <img src="/brand/checkbot-square.png" alt="CheckBot CRM" />
    </div>
    <div className="kpi-grid">
      <Kpi label="Ventas reservadas" value={money(reservedSales)} tone="yellow" icon={Home} />
      <Kpi label="Total pagado" value={money(totals.totalPaid)} tone="purple" icon={CreditCard} />
      <Kpi label="Balance pendiente" value={money(totals.balance)} tone="amber" icon={WalletCards} />
      <Kpi label="Mora" value={money(totals.mora)} tone="red" icon={AlertTriangle} />
      <Kpi label="Comisiones" value={money(totals.commissions)} tone="purple" icon={BadgeDollarSign} />
      <Kpi label="Unidades disponibles" value={String(available)} tone="slate" icon={Building2} />
    </div>
    <div className="dashboard-grid">
      <section className="panel wide"><PanelTitle icon={BarChart3} title="Facturado vs pagado" /><MiniBars invoices={invoices} payments={payments} /></section>
      <section className="panel"><PanelTitle icon={Home} title="Inventario" /><div className="legend">{['Disponible', 'Reservada', 'En contrato', 'Vendida'].map((status) => <span key={status}><i />{status}: {units.filter((u: Unit) => u.status === status).length}</span>)}</div></section>
      <section className="panel"><PanelTitle icon={Sparkles} title="Flujo activo" /><div className="insights"><p>Contratos: {contracts.length}</p><p>Facturas: {invoices.length}</p><p>Pagos: {payments.length}</p><p>Comisiones generadas: {commissions.length}</p></div></section>
    </div>
  </>
}

function Kpi({ label, value, tone, icon: Icon }: { label: string; value: string; tone: string; icon: typeof Home }) {
  return <article className={`kpi tone-${tone}`}><div className="kpi-icon"><Icon size={22} /></div><p>{label}</p><strong>{value}</strong><span>Supabase</span></article>
}

function Clients({ clients, sellers, units, selectedUnitId, setSelectedUnitId, names, createClient, updateClient, deleteClient, createReservationFromClient }: { clients: Client[]; sellers: Seller[]; units: Unit[]; selectedUnitId: string; setSelectedUnitId: (id: string) => void; names: any; createClient: (form: FormState) => Promise<void>; updateClient: (client: Client, form?: FormState) => Promise<void>; deleteClient: (id: string) => Promise<void>; createReservationFromClient: (id: string) => Promise<void> }) {
  const [form, setForm] = useState<FormState>({ name: '', phone: '' })
  const [error, setError] = useState('')
  const [query, setQuery] = useState('')
  const [editingId, setEditingId] = useState('')
  const rows = clients.filter((c) => c.name.toLowerCase().includes(query.toLowerCase()) || c.phone.includes(query))
  const save = async () => {
    const missing = required(form, ['name', 'phone'])
    if (missing.length) return setError(`Campos obligatorios: ${missing.join(', ')}`)
    const client = clients.find((item) => item.id === editingId)
    if (client) await updateClient(client, form)
    else await createClient(form)
    setForm({ name: '', phone: '' }); setEditingId(''); setError('')
  }
  const edit = (client: Client) => {
    setEditingId(client.id)
    setForm({ name: client.name, phone: client.phone })
  }
  return <CrudPage title="Clientes" text="Crear, buscar, editar, eliminar y generar reserva desde cliente." query={query} setQuery={setQuery} form={form} setForm={setForm} error={error} onSave={save} fields={['name', 'phone']}>
    {editingId && <div className="form-panel"><span className="form-error">Editando cliente seleccionado.</span><button className="secondary-button" onClick={() => { setEditingId(''); setForm({ name: '', phone: '' }) }}>Cancelar edición</button></div>}
    <UnitSelector units={units} selectedUnitId={selectedUnitId} setSelectedUnitId={setSelectedUnitId} names={names} />
    <DataTable columns={['Codigo', 'Cliente', 'Telefono', 'Vendedor', 'Acciones']} rows={rows.map((c) => [c.code, c.name, c.phone, sellers.find((s) => s.id === c.sellerId)?.name ?? '-', <RowActions onReserve={() => createReservationFromClient(c.id)} onEdit={() => edit(c)} onDelete={() => deleteClient(c.id)} />])} />
  </CrudPage>
}

function UnitSelector({ units, selectedUnitId, setSelectedUnitId, names }: { units: Unit[]; selectedUnitId: string; setSelectedUnitId: (id: string) => void; names: any }) {
  const [unitQuery, setUnitQuery] = useState('')
  const unitRows = units.filter((unit) => `${unit.code} ${unit.type} ${names.project(unit.projectId)} ${money(unit.price)}`.toLowerCase().includes(unitQuery.toLowerCase()))
  return <div className="form-panel">
    <input placeholder="Buscar unidad disponible..." value={unitQuery} onChange={(event) => setUnitQuery(event.target.value)} />
    <select value={selectedUnitId} onChange={(event) => setSelectedUnitId(event.target.value)}>
      <option value="">Seleccionar unidad</option>
      {unitRows.map((unit) => <option key={unit.id} value={unit.id}>{unit.code} · {names.project(unit.projectId)} · {money(unit.price)}</option>)}
    </select>
    <span className="form-error">{units.length === 1 ? 'Unidad disponible seleccionada automaticamente.' : selectedUnitId ? 'Unidad lista para reservar.' : 'Selecciona una unidad antes de reservar.'}</span>
  </div>
}

function Prospects({ prospects, projects, createProspect, updateProspectStage, deleteProspect }: { prospects: Prospect[]; projects: Project[]; createProspect: (form: FormState) => Promise<void>; updateProspectStage: (prospect: Prospect, stage: string) => Promise<void>; deleteProspect: (id: string) => Promise<void> }) {
  const [form, setForm] = useState<FormState>({ name: '', value: '', projectId: '' })
  const [error, setError] = useState('')
  useEffect(() => {
    if (projects.length === 1 && form.projectId !== projects[0].id) {
      setForm((current) => ({ ...current, projectId: projects[0].id }))
    }
  }, [projects, form.projectId])
  const save = async () => {
    const missing = required(form, ['name', 'value', 'projectId'])
    if (missing.length) return setError(`Campos obligatorios: ${missing.join(', ')}`)
    await createProspect(form)
    setForm({ name: '', value: '', projectId: projects.length === 1 ? projects[0].id : '' }); setError('')
  }
  return <CrudPage title="Prospectos" text="Crear prospectos y editar/eliminar oportunidades." form={form} setForm={setForm} fields={['name', 'value']} error={error} onSave={save}>
    <div className="form-panel">
      <select value={form.projectId ?? ''} onChange={(event) => setForm({ ...form, projectId: event.target.value })}>
        <option value="">Seleccionar proyecto de interes</option>
        {projects.map((project) => <option key={project.id} value={project.id}>{project.name}</option>)}
      </select>
      <span className="form-error">{projects.length === 1 ? 'Proyecto seleccionado automaticamente.' : form.projectId ? 'Proyecto listo para el prospecto.' : 'Selecciona el proyecto antes de guardar.'}</span>
    </div>
    <DataTable columns={['Prospecto', 'Etapa', 'Proyecto', 'Valor', 'Acciones']} rows={prospects.map((p) => [p.name, p.stage, projects.find((x) => x.id === p.projectId)?.name ?? '-', money(p.value), <RowActions onEdit={() => updateProspectStage(p, 'Contactado')} onDelete={() => deleteProspect(p.id)} />])} />
  </CrudPage>
}

function SalesFunnel({ prospects, updateProspectStage }: { prospects: Prospect[]; updateProspectStage: (prospect: Prospect, stage: string) => Promise<void> }) {
  const advance = (stage: string) => {
    const index = stages.indexOf(stage)
    const prospect = prospects.find((p) => p.stage === stage)
    if (!prospect || index >= stages.length - 1) return
    updateProspectStage(prospect, stages[index + 1])
  }
  return <><PageIntro title="Embudo de ventas" text="Filtro por etapas y avance de oportunidades." /><div className="pipeline">{stages.map((stage) => {
    const items = prospects.filter((p) => p.stage === stage); const value = items.reduce((s, p) => s + p.value, 0)
    return <article className="pipeline-card" key={stage}><div><span /><strong>{stage}</strong></div><b>{items.length}</b><p>{money(value)}</p><button onClick={() => advance(stage)}>Avanzar etapa</button></article>
  })}</div></>
}

function Projects({ projects, createProject, updateProject, deleteProject, units }: { projects: Project[]; createProject: (form: FormState) => Promise<void>; updateProject: (project: Project, form?: FormState) => Promise<void>; deleteProject: (id: string) => Promise<void>; units: Unit[] }) {
  const [form, setForm] = useState<FormState>({ name: '', stage: 'Preventa' })
  const [editingId, setEditingId] = useState('')
  const [error, setError] = useState('')
  const save = async () => {
    const missing = required(form, ['name', 'stage'])
    if (missing.length) return setError(`Campos obligatorios: ${missing.join(', ')}`)
    const project = projects.find((item) => item.id === editingId)
    if (project) await updateProject(project, form)
    else await createProject(form)
    setForm({ name: '', stage: 'Preventa' }); setEditingId(''); setError('')
  }
  const edit = (project: Project) => {
    setEditingId(project.id)
    setForm({ name: project.name, stage: project.stage })
  }
  return <><PageIntro title="Proyectos" text="Crear, editar, eliminar y ver unidades por proyecto." /><div className="form-panel"><input placeholder="Nombre del proyecto" value={form.name} onChange={(event) => setForm({ ...form, name: event.target.value })} /><select value={form.stage} onChange={(event) => setForm({ ...form, stage: event.target.value })}><option>Planificacion</option><option>Preventa</option><option>Construccion</option><option>Entrega</option><option>Cerrado</option></select><button className="primary-button" onClick={save}>{editingId ? 'Actualizar proyecto' : 'Guardar proyecto'}</button>{editingId && <button className="secondary-button" onClick={() => { setEditingId(''); setForm({ name: '', stage: 'Preventa' }) }}>Cancelar</button>}{error && <span className="form-error">{error}</span>}</div><div className="project-list">{projects.map((p) => <article className="project-card" key={p.id}><div className="project-head"><div><h3>{p.name}</h3><p>{p.stage} · {units.filter((u) => u.projectId === p.id).length} unidades</p></div><StatusBadge value={`${p.progress}%`} /></div><div className="progress"><i style={{ width: `${p.progress}%` }} /></div><div className="action-row"><button className="secondary-button" onClick={() => edit(p)}>Editar</button><button className="secondary-button" onClick={() => deleteProject(p.id)}>Eliminar</button></div></article>)}</div></>
}

function ProjectStages({ projects, projectStages, updateProjectStage }: { projects: Project[]; projectStages: ProjectStageRow[]; updateProjectStage: (project: Project) => Promise<void> }) {
  return <><PageIntro title="Etapas de proyectos" text="Actualizar avance de planificacion, preventa, construccion y entrega." /><DataTable columns={['Proyecto', 'Etapa', 'Avance', 'Accion']} rows={projects.map((p) => { const stage = projectStages.find((item) => item.project_id === p.id); return [p.name, stage?.name ?? p.stage, `${Math.round(stage?.progress_percent ?? p.progress)}%`, <button className="secondary-button" onClick={() => updateProjectStage(p)}>Actualizar</button>] })} /></>
}

function Units({ units, projects, createUnit, updateUnit, deleteUnit }: { units: Unit[]; projects: Project[]; createUnit: (form: FormState) => Promise<void>; updateUnit: (unit: Unit, form?: FormState) => Promise<void>; deleteUnit: (id: string) => Promise<void> }) {
  const [status, setStatus] = useState('Todas')
  const [form, setForm] = useState<FormState>({ projectId: '', type: 'Apartamento', floor: '', rooms: '2', price: '', status: 'Disponible' })
  const [editingId, setEditingId] = useState('')
  const [error, setError] = useState('')
  const rows = status === 'Todas' ? units : units.filter((u) => u.status === status)
  useEffect(() => {
    if (!form.projectId && projects.length === 1) setForm((current) => ({ ...current, projectId: projects[0].id }))
  }, [projects, form.projectId])
  const reset = () => { setEditingId(''); setForm({ projectId: projects.length === 1 ? projects[0].id : '', type: 'Apartamento', floor: '', rooms: '2', price: '', status: 'Disponible' }) }
  const save = async () => {
    const missing = required(form, ['projectId', 'type', 'price'])
    if (missing.length) return setError(`Campos obligatorios: ${missing.join(', ')}`)
    const unit = units.find((item) => item.id === editingId)
    if (unit) await updateUnit(unit, form)
    else await createUnit(form)
    reset(); setError('')
  }
  const edit = (unit: Unit) => {
    setEditingId(unit.id)
    setForm({ projectId: unit.projectId, type: unit.type, floor: unit.floor, rooms: String(unit.rooms), price: String(unit.price), status: unit.status })
  }
  return <><PageIntro title="Unidades" text="Filtros, edición, eliminación y disponibilidad." /><div className="form-panel"><select value={form.projectId} onChange={(event) => setForm({ ...form, projectId: event.target.value })}><option value="">Seleccionar proyecto</option>{projects.map((project) => <option key={project.id} value={project.id}>{project.name}</option>)}</select><input placeholder="Tipo" value={form.type} onChange={(event) => setForm({ ...form, type: event.target.value })} /><input placeholder="Piso" value={form.floor} onChange={(event) => setForm({ ...form, floor: event.target.value })} /><input placeholder="Habitaciones" value={form.rooms} onChange={(event) => setForm({ ...form, rooms: event.target.value })} /><input placeholder="Precio" value={form.price} onChange={(event) => setForm({ ...form, price: event.target.value })} /><select value={form.status} onChange={(event) => setForm({ ...form, status: event.target.value })}><option>Disponible</option><option>Reservada</option><option>En contrato</option><option>Vendida</option><option>Entregada</option></select><button className="primary-button" onClick={save}>{editingId ? 'Actualizar unidad' : 'Guardar unidad'}</button>{editingId && <button className="secondary-button" onClick={reset}>Cancelar</button>}{error && <span className="form-error">{error}</span>}</div><Filters values={['Todas', 'Disponible', 'Reservada', 'En contrato', 'Vendida']} active={status} setActive={setStatus} /><DataTable columns={['Unidad', 'Proyecto', 'Tipo', 'Precio', 'Estado', 'Acciones']} rows={rows.map((u) => [u.code, projects.find((p) => p.id === u.projectId)?.name ?? '-', u.type, money(u.price), u.status, <RowActions onEdit={() => edit(u)} onDelete={() => deleteUnit(u.id)} />])} /></>
}

function Availability(props: { units: Unit[]; projects: Project[]; createUnit: (form: FormState) => Promise<void>; updateUnit: (unit: Unit, form?: FormState) => Promise<void>; deleteUnit: (id: string) => Promise<void> }) { return <Units {...props} /> }

function Reservations({ reservations, units, selectedUnitId, setSelectedUnitId, names, convertReservationToContract, updateReservation, deleteReservation }: any) {
  const [editingId, setEditingId] = useState('')
  const [form, setForm] = useState<FormState>({ amount: '', due: '', status: 'Activa' })
  const [error, setError] = useState('')
  const edit = (reservation: Reservation) => {
    setEditingId(reservation.id)
    setForm({ amount: String(reservation.amount), due: reservation.due, status: reservation.status })
  }
  const save = async () => {
    const reservation = reservations.find((item: Reservation) => item.id === editingId)
    if (!reservation) return
    const missing = required(form, ['amount', 'status'])
    if (missing.length) return setError(`Campos obligatorios: ${missing.join(', ')}`)
    await updateReservation(reservation, form)
    setEditingId(''); setForm({ amount: '', due: '', status: 'Activa' }); setError('')
  }
  return <><PageIntro title="Reservas" text="Cliente -> reserva -> contrato." /><UnitSelector units={units.filter((unit: Unit) => unit.status === 'Disponible')} selectedUnitId={selectedUnitId} setSelectedUnitId={setSelectedUnitId} names={names} />{editingId && <div className="form-panel"><input placeholder="Monto" value={form.amount} onChange={(event) => setForm({ ...form, amount: event.target.value })} /><input placeholder="Vence yyyy-mm-dd" value={form.due} onChange={(event) => setForm({ ...form, due: event.target.value })} /><select value={form.status} onChange={(event) => setForm({ ...form, status: event.target.value })}><option>Activa</option><option>Vencida</option><option>Convertida a contrato</option><option>Cancelada</option></select><button className="primary-button" onClick={save}>Actualizar reserva</button><button className="secondary-button" onClick={() => setEditingId('')}>Cancelar</button>{error && <span className="form-error">{error}</span>}</div>}<DataTable columns={['Reserva', 'Cliente', 'Unidad', 'Monto', 'Estado', 'Acciones']} rows={reservations.map((r: Reservation) => [r.number, names.client(r.clientId), names.unit(r.unitId), money(r.amount), r.status, <div className="mini-actions"><button onClick={() => convertReservationToContract(r.id)}>Crear contrato {r.number}</button><button onClick={() => edit(r)}>Editar</button><button onClick={() => deleteReservation(r.id)}>Eliminar</button></div>])} /></>
}

function Contracts({ contracts, names, generatePaymentPlan }: any) {
  return <><PageIntro title="Contratos" text="Contrato -> plan de pago -> facturacion." /><DataTable columns={['Contrato', 'Cliente', 'Unidad', 'Precio', 'Estado', 'Acciones']} rows={contracts.map((c: Contract) => [c.number, names.client(c.clientId), names.unit(c.unitId), money(c.price), c.status, <button className="secondary-button" onClick={() => generatePaymentPlan(c.id)}>Plan de pago {c.number}</button>])} /></>
}

function DigitalContract({ contracts, documents, selectedContractId, setSelectedContractId, attachContractPdf, signContract }: { contracts: Contract[]; documents: DocumentRow[]; selectedContractId: string; setSelectedContractId: (id: string) => void; attachContractPdf: (contractId: string, file?: File | null) => Promise<void>; signContract: (contractId: string) => Promise<void> }) {
  const [query, setQuery] = useState('')
  useEffect(() => {
    if (contracts.length === 1 && selectedContractId !== contracts[0].id) setSelectedContractId(contracts[0].id)
  }, [contracts, selectedContractId, setSelectedContractId])
  const filteredContracts = contracts.filter((item) => `${item.number} ${item.status} ${money(item.price)}`.toLowerCase().includes(query.toLowerCase()))
  const contract = contracts.find((item) => item.id === selectedContractId) || (contracts.length === 1 ? contracts[0] : undefined)
  const contractDocs = documents.filter((document) => document.contract_id === contract?.id)
  return <><PageIntro title="Contrato digital" text="Adjuntar PDF, firma e historial." /><div className="form-panel"><input placeholder="Buscar contrato..." value={query} onChange={(event) => setQuery(event.target.value)} /><select value={selectedContractId} onChange={(event) => setSelectedContractId(event.target.value)}><option value="">Seleccionar contrato</option>{filteredContracts.map((item) => <option key={item.id} value={item.id}>{item.number} · {money(item.price)} · {item.status}</option>)}</select><span className="form-error">{contract ? 'Contrato listo para documento digital.' : 'Selecciona un contrato antes de adjuntar o firmar.'}</span></div><div className="module-grid three"><ModuleCard title="PDF" value={contract?.pdfAttached ? 'Adjuntado' : 'Pendiente'} status={contract?.pdfAttached ? 'Activo' : 'Pendiente'} icon={FileText} /><ModuleCard title="Firma" value={contract?.signed ? 'Firmado' : 'Sin firma'} status={contract?.signed ? 'Activo' : 'Pendiente'} icon={FileCheck2} /><ModuleCard title="Historial" value={`${contractDocs.length || contract?.history.length || 0} eventos`} status="Activo" icon={ListChecks} /></div><div className="action-row"><label className="primary-button">Adjuntar PDF<input type="file" accept="application/pdf" hidden onChange={(event) => contract && attachContractPdf(contract.id, event.target.files?.[0])} /></label><button className="secondary-button" onClick={() => contract && signContract(contract.id)}>Firmar contrato</button></div><Timeline items={[...contractDocs.map((document) => `${document.type}: ${document.name}`), ...(contract?.history ?? [])]} /></>
}

function Invoices({ invoices, activeContracts, units, projects, selectedContractId, setSelectedContractId, createInvoice, names }: any) {
  const [contractQuery, setContractQuery] = useState('')
  const contractRows = activeContracts.filter((contract: Contract) => {
    const unit = units.find((item: Unit) => item.id === contract.unitId)
    const project = projects.find((item: Project) => item.id === unit?.projectId)
    return `${contract.number} ${names.client(contract.clientId)} ${unit?.code ?? ''} ${project?.name ?? ''} ${money(contract.price)}`.toLowerCase().includes(contractQuery.toLowerCase())
  })
  return <><PageIntro title="Facturacion" text="Inicial, separación, cuotas, mora y balance pendiente." /><div className="form-panel"><input placeholder="Buscar contrato por cliente, proyecto o numero..." value={contractQuery} onChange={(event) => setContractQuery(event.target.value)} /><select value={selectedContractId} onChange={(event) => setSelectedContractId(event.target.value)}><option value="">Seleccionar contrato</option>{contractRows.map((contract: Contract) => { const unit = units.find((item: Unit) => item.id === contract.unitId); const project = projects.find((item: Project) => item.id === unit?.projectId); return <option key={contract.id} value={contract.id}>{contract.number} · {names.client(contract.clientId)} · {project?.name ?? 'Proyecto'} · {names.unit(contract.unitId)}</option> })}</select><span className="form-error">{selectedContractId ? 'Contrato listo para facturar.' : 'Selecciona un contrato activo.'}</span></div><div className="action-row"><button className="primary-button" onClick={() => createInvoice('Separacion', 150000)}>Separacion</button><button className="primary-button" onClick={() => createInvoice('Inicial', 480000)}>Inicial</button><button className="primary-button" onClick={() => createInvoice('Cuota', 125000)}>Cuota</button><button className="secondary-button" onClick={() => createInvoice('Mora', 24000)}>Mora</button></div><DataTable columns={['Factura', 'Cliente', 'Concepto', 'Total', 'Pagado', 'Balance', 'Estado']} rows={invoices.map((i: Invoice) => [i.number, names.client(i.clientId), i.concept, money(i.total), money(i.paid), money(i.total - i.paid), i.status])} /></>
}

function Collections({ invoices, createCollectionReminder, createCollectionAlert, names }: any) {
  const pending = invoices.filter((i: Invoice) => i.total > i.paid)
  return <><PageIntro title="Cobranza" text="Promesas, recordatorios, mora y alertas." /><div className="action-row"><button className="primary-button" onClick={() => createCollectionReminder()}>Crear recordatorio</button><button className="secondary-button" onClick={createCollectionAlert}>Crear alerta</button></div><DataTable columns={['Factura', 'Cliente', 'Pendiente', 'Estado', 'Accion']} rows={pending.map((i: Invoice) => [i.number, names.client(i.clientId), money(i.total - i.paid), i.status, <button className="secondary-button" onClick={() => createCollectionReminder(i.id)}>Recordatorio</button>])} /></>
}

function Payments({ invoices, payments, names, registerPayment }: any) {
  const pendingInvoices = invoices.filter((i: Invoice) => i.total > i.paid)
  return <><PageIntro title="Pagos" text="Pago -> estado de cuenta." /><DataTable columns={['Factura pendiente', 'Cliente', 'Balance', 'Estado', 'Accion']} rows={pendingInvoices.map((i: Invoice) => [i.number, names.client(i.clientId), money(i.total - i.paid), i.status, <button className="primary-button" onClick={() => registerPayment(i.id)}>Registrar pago</button>])} /><DataTable columns={['Pago', 'Cliente', 'Factura', 'Monto', 'Metodo']} rows={payments.map((p: Payment) => [p.number, names.client(p.clientId), invoices.find((i: Invoice) => i.id === p.invoiceId)?.number ?? '-', money(p.amount), p.method])} /></>
}

function Reminders({ reminders, clients, sendReminder }: { reminders: Reminder[]; clients: Client[]; sendReminder: (id: string) => Promise<void> }) {
  return <><PageIntro title="Recordatorios" text="Enviar y actualizar seguimientos." /><DataTable columns={['Cliente', 'Motivo', 'Fecha', 'Estado', 'Accion']} rows={reminders.map((r) => [clients.find((c) => c.id === r.clientId)?.name ?? '-', r.reason, r.date, r.status, <button className="secondary-button" onClick={() => sendReminder(r.id)}>Enviar</button>])} /></>
}

function AccountStatement({ invoices, payments, totals, names }: any) {
  return <><PageIntro title="Estado de cuenta" text="Balance pendiente, cuotas, mora y total pagado sincronizados con Supabase." /><div className="module-grid four"><ModuleCard title="Facturado" value={money(totals.totalBilled)} status="Activo" icon={ReceiptText} /><ModuleCard title="Pagado" value={money(totals.totalPaid)} status="Activo" icon={CreditCard} /><ModuleCard title="Mora" value={money(totals.mora)} status={totals.mora ? 'En mora' : 'Activo'} icon={AlertTriangle} /><ModuleCard title="Balance" value={money(totals.balance)} status="Pendiente" icon={WalletCards} /></div><DataTable columns={['Factura', 'Cliente', 'Cargo', 'Pago', 'Balance', 'Estado']} rows={invoices.map((i: Invoice) => [i.number, names.client(i.clientId), money(i.total), money(i.paid), money(i.total - i.paid), i.status])} /></>
}

function Alerts({ alerts, resolveAlert }: { alerts: Alert[]; resolveAlert: (id: string) => Promise<void> }) {
  return <><PageIntro title="Alertas" text="Resolver alertas y dejar trazabilidad en Supabase." /><DataTable columns={['Tipo', 'Detalle', 'Prioridad', 'Accion']} rows={alerts.map((a) => [a.type, a.detail, a.priority, <button className="secondary-button" onClick={() => resolveAlert(a.id)}>Resolver {a.type}</button>])} /></>
}

function Commissions({ commissions, contracts, sellers, names, totals, ensureCommissions }: any) {
  return <><PageIntro title="Comisiones" text="Venta -> comision de vendedor, broker o supervisor." action="Generar pendientes" onAction={ensureCommissions} /><div className="module-grid three"><ModuleCard title="Total comisiones" value={money(totals.commissions)} status="Pendiente" icon={BadgeDollarSign} /><ModuleCard title="Vendedores" value={String(sellers.filter((s: Seller) => s.role === 'Vendedor').length)} status="Activo" icon={Users} /><ModuleCard title="Brokers" value={String(sellers.filter((s: Seller) => s.role === 'Broker').length)} status="Activo" icon={Landmark} /></div><DataTable columns={['Contrato', 'Persona', 'Rol', 'Base', 'Comision']} rows={commissions.map((commission: CommissionRow) => { const contract = contracts.find((c: Contract) => c.id === commission.contract_id); const seller = sellers.find((s: Seller) => s.id === commission.seller_id); return [contract?.number ?? '-', names.seller(commission.seller_id ?? ''), seller?.role ?? '-', money(commission.base_amount), money(commission.amount)] })} /></>
}

function People({ people, updateTeamMember, deleteTeamMember, title }: { people: Seller[]; updateTeamMember: (person: Seller) => Promise<void>; deleteTeamMember: (id: string) => Promise<void>; title: string }) {
  return <><PageIntro title={title} text="Editar tasas y desactivar personas del equipo comercial." /><DataTable columns={['Nombre', 'Rol', 'Tasa', 'Accion']} rows={people.map((p) => [p.name, p.role, `${(p.rate * 100).toFixed(2)}%`, <RowActions onEdit={() => updateTeamMember(p)} onDelete={() => deleteTeamMember(p.id)} />])} /></>
}

function CheckbotCrm() { return <><PageIntro title="Checkbot CRM" text="Modulo reservado de Marketing." /><section className="checkbot-crm-page"><Bot size={34} /><div><span>Marketing</span><h2>Checkbot CRM</h2><p>Preparado para su funcion futura.</p></div></section></> }
function Automations({ rules, runs, logs, message, runningKey, executeAutomation, toggleAutomation }: { rules: AutomationRuleRow[]; runs: AutomationRunRow[]; logs: AutomationLogRow[]; message: string; runningKey: string; executeAutomation: (ruleKey: string) => Promise<void>; toggleAutomation: (rule: AutomationRuleRow) => Promise<void> }) {
  const formatDate = (value: string | null) => value ? new Date(value).toLocaleString('es-DO') : '-'
  const lastRunFor = (ruleKey: string) => runs.find((run) => run.rule_key === ruleKey)
  const runCountFor = (ruleKey: string) => runs.filter((run) => run.rule_key === ruleKey).length
  const resultLabel = (run?: AutomationRunRow) => {
    if (!run) return 'Pendiente'
    if (run.status === 'success') return 'Ejecutada correctamente'
    if (run.status === 'error') return 'Error de ejecución'
    return 'Pendiente'
  }
  return <>
    <PageIntro title="Automatizaciones" text="Motor real conectado a Supabase para reglas operativas internas." />
    <div className="module-grid four">
      <ModuleCard title="Reglas" value={String(rules.length)} status="Activo" icon={Sparkles} />
      <ModuleCard title="Activas" value={String(rules.filter((rule) => rule.is_active).length)} status="Activo" icon={CheckCircle2} />
      <ModuleCard title="Ejecuciones" value={String(runs.length)} status="Activo" icon={ListChecks} />
      <ModuleCard title="Último mensaje" value={message} status={message === 'Error de ejecución' ? 'En mora' : message === 'Pendiente' ? 'Pendiente' : 'Activo'} icon={AlertTriangle} />
    </div>
    {rules.length === 0 && <section className="panel empty-state"><img className="empty-state-mark" src="/brand/checkbot-isotype.png" alt="CheckBot CRM" /><strong>No hay reglas de automatizacion cargadas desde Supabase.</strong><span>Verifica que `automation_rules` tenga registros para tu empresa y que las politicas RLS permitan leerlos.</span></section>}
    <section className="automation-rule-grid">
      {rules.map((rule) => {
        const lastRun = lastRunFor(rule.key)
        const isRunning = runningKey === rule.key
        return <article className="automation-rule-card" key={rule.id}>
          <div className="automation-rule-head">
            <div>
              <span>{rule.key}</span>
              <h3>{rule.name}</h3>
              <p>{rule.description ?? 'Regla operativa conectada a Supabase.'}</p>
            </div>
            <StatusBadge value={rule.is_active ? 'Activa' : 'Inactiva'} />
          </div>
          <div className="automation-rule-metrics">
            <span>Última ejecución <strong>{formatDate(rule.last_run_at)}</strong></span>
            <span>Próxima ejecución <strong>{formatDate(rule.next_run_at)}</strong></span>
            <span>Total ejecuciones <strong>{runCountFor(rule.key)}</strong></span>
            <span>Último resultado <strong>{resultLabel(lastRun)}</strong></span>
          </div>
          <div className="action-row">
            <button className="primary-button" disabled={isRunning} onClick={() => executeAutomation(rule.key)}>{isRunning ? 'Ejecutando...' : 'Ejecutar ahora'}</button>
            <button className="secondary-button" onClick={() => toggleAutomation(rule)}>{rule.is_active ? 'Desactivar' : 'Activar'}</button>
          </div>
        </article>
      })}
    </section>
    <DataTable columns={['Historial', 'Estado', 'Inicio', 'Fin', 'Resultado', 'Error']} rows={runs.map((run) => [
      run.rule_key,
      resultLabel(run),
      formatDate(run.started_at),
      formatDate(run.finished_at),
      JSON.stringify(run.summary),
      run.error_message ?? '-',
    ])} />
    <DataTable columns={['Logs', 'Nivel', 'Mensaje', 'Fecha', 'Contexto']} rows={logs.map((log) => [
      log.rule_key,
      log.level,
      log.message,
      formatDate(log.created_at),
      JSON.stringify(log.context),
    ])} />
  </>
}
function SettingsPage({ roles }: { roles: RoleRow[]; profile: ProfileRow | null }) { return <><PageIntro title="Roles y permisos" text="Permisos por modulo sincronizados con Supabase." /><div className="role-grid">{roles.map((r) => <article className="role-card" key={r.id}><ShieldCheck size={22} /><strong>{r.name}</strong><p>{Object.keys(r.permissions ?? {}).length || 'Sin'} reglas configuradas.</p></article>)}</div></> }

function CrudPage({ title, text, form, setForm, fields, error, onSave, children, query, setQuery }: any) {
  return <><PageIntro title={title} text={text} /><div className="form-panel">{fields.map((field: string) => <input key={field} placeholder={field} value={form[field] ?? ''} onChange={(e) => setForm({ ...form, [field]: e.target.value })} />)}<button className="primary-button" onClick={onSave}>Guardar</button>{setQuery && <input placeholder="Buscar" value={query} onChange={(e) => setQuery(e.target.value)} />}{error && <span className="form-error">{error}</span>}</div>{children}</>
}

function DataTable({ columns, rows }: { columns: string[]; rows: any[][] }) {
  const [query, setQuery] = useState('')
  const filtered = rows.filter((row) => row.join(' ').toLowerCase().includes(query.toLowerCase()))
  const exportCsv = () => {
    const csv = [columns, ...filtered].map((row) => row.map((cell) => `"${String(typeof cell === 'string' || typeof cell === 'number' ? cell : '').replace(/"/g, '""')}"`).join(',')).join('\n')
    const link = document.createElement('a')
    link.href = URL.createObjectURL(new Blob([csv], { type: 'text/csv;charset=utf-8;' }))
    link.download = 'checkbot-export.csv'
    link.click()
    URL.revokeObjectURL(link.href)
  }
  return <div className="table-panel"><div className="table-tools"><div className="search table-search"><Search size={18} /><input placeholder="Buscar en tabla..." value={query} onChange={(e) => setQuery(e.target.value)} /></div><button className="secondary-button" onClick={exportCsv}>Exportar</button></div><div className="table-scroll"><table><thead><tr>{columns.map((c) => <th key={c}>{c}</th>)}</tr></thead><tbody>{filtered.map((row, i) => <tr key={i}>{row.map((cell, j) => <td key={j}>{typeof cell === 'string' && j === row.length - 1 ? <StatusBadge value={cell} /> : cell}</td>)}</tr>)}</tbody></table>{filtered.length === 0 && <div className="table-empty-state"><img className="empty-state-mark" src="/brand/checkbot-isotype.png" alt="CheckBot CRM" /><strong>No hay datos para mostrar</strong><span>Cuando tengas registros, apareceran aqui automaticamente.</span></div>}</div></div>
}

function RowActions({ onEdit, onDelete, onReserve, onConvert }: any) { return <div className="mini-actions">{onReserve && <button onClick={onReserve}>Reservar</button>}{onConvert && <button onClick={onConvert}>Crear contrato</button>}<button onClick={onEdit}>Editar</button><button onClick={onDelete}>Eliminar</button></div> }
function Filters({ values, active, setActive }: any) { return <div className="segmented">{values.map((v: string) => <button className={active === v ? 'active' : ''} key={v} onClick={() => setActive(v)}>{v}</button>)}</div> }
function PanelTitle({ icon: Icon, title }: { icon: typeof Home; title: string }) { return <div className="panel-title"><Icon size={20} /><h3>{title}</h3></div> }
function StatusBadge({ value }: { value: string }) { const v = value.toLowerCase(); const tone = v.includes('mora') || v.includes('vencida') || v.includes('alta') ? 'danger' : v.includes('pendiente') || v.includes('parcial') || v.includes('reservada') ? 'warning' : 'success'; return <span className={`badge ${tone}`}>{value}</span> }
function ModuleCard({ title, value, status, icon: Icon }: { title: string; value: string; status: string; icon: typeof Home }) { return <article className="module-card"><Icon size={22} /><div><span>{title}</span><strong>{value}</strong></div><StatusBadge value={status} /></article> }
function Timeline({ items }: { items: string[] }) { return <section className="panel"><div className="timeline">{items.map((item) => <span key={item}>{item}</span>)}</div></section> }
function MiniBars({ invoices, payments }: { invoices: Invoice[]; payments: Payment[] }) { const billed = invoices.reduce((s, i) => s + i.total, 0); const paid = payments.reduce((s, p) => s + p.amount, 0); return <div className="mini-bars"><span style={{ height: `${Math.max(20, billed / 50000)}px` }}>Facturado {money(billed)}</span><span style={{ height: `${Math.max(20, paid / 50000)}px` }}>Pagado {money(paid)}</span></div> }

export default App

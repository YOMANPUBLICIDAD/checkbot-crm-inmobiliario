import type { Alert, Client, Contract, Invoice, Payment, Project, Prospect, Reminder, Reservation, Seller, Unit } from '../types'

export type AppData = {
  companyId: string
  clients: Client[]
  projects: Project[]
  units: Unit[]
  reservations: Reservation[]
  contracts: Contract[]
  invoices: Invoice[]
  payments: Payment[]
  sellers: Seller[]
  reminders: Reminder[]
  alerts: Alert[]
}

const clientTypeToUi = (value?: string): Client['type'] => {
  if (value === 'investor') return 'Inversionista'
  if (value === 'company') return 'Empresa'
  if (value === 'broker') return 'Broker'
  return 'Comprador'
}

const clientTypeToDb = (value: Client['type']) => {
  if (value === 'Inversionista') return 'investor'
  if (value === 'Empresa') return 'company'
  if (value === 'Broker') return 'broker'
  return 'buyer'
}

const unitStatusToUi = (value?: string): Unit['status'] => {
  if (value === 'reserved') return 'Reservada'
  if (value === 'sold') return 'Vendida'
  if (value === 'in_contract') return 'En contrato'
  if (value === 'delivered' || value === 'paid') return 'Entregada'
  return 'Disponible'
}

const unitStatusToDb = (value: Unit['status']) => {
  if (value === 'Reservada') return 'reserved'
  if (value === 'Vendida') return 'sold'
  if (value === 'En contrato') return 'in_contract'
  if (value === 'Entregada') return 'delivered'
  return 'available'
}

const reservationStatusToUi = (value?: string): Reservation['status'] => {
  if (value === 'expired') return 'Vencida'
  if (value === 'converted') return 'Convertida a contrato'
  if (value === 'cancelled' || value === 'refunded') return 'Cancelada'
  return 'Activa'
}

const reservationStatusToDb = (value: Reservation['status']) => {
  if (value === 'Vencida') return 'expired'
  if (value === 'Convertida a contrato') return 'converted'
  if (value === 'Cancelada') return 'cancelled'
  return 'active'
}

const contractStatusToUi = (value?: string): Contract['status'] => {
  if (value === 'draft' || value === 'review') return 'Borrador'
  if (value === 'overdue') return 'En mora'
  if (value === 'completed' || value === 'delivered') return 'Completado'
  return 'Activo'
}

const contractStatusToDb = (value: Contract['status']) => {
  if (value === 'Borrador') return 'draft'
  if (value === 'En mora') return 'overdue'
  if (value === 'Completado') return 'completed'
  return 'active'
}

const invoiceStatusToUi = (value?: string): Invoice['status'] => {
  if (value === 'partial') return 'Parcial'
  if (value === 'paid') return 'Pagada'
  if (value === 'overdue') return 'Vencida'
  return 'Emitida'
}

const invoiceStatusToDb = (value: Invoice['status']) => {
  if (value === 'Parcial') return 'partial'
  if (value === 'Pagada') return 'paid'
  if (value === 'Vencida') return 'overdue'
  return 'issued'
}

const conceptToUi = (value?: string): Invoice['concept'] => {
  const lower = (value ?? '').toLowerCase()
  if (lower.includes('inicial')) return 'Inicial'
  if (lower.includes('cuota')) return 'Cuota'
  if (lower.includes('mora')) return 'Mora'
  return 'Separacion'
}

export const mapDb = {
  client(row: any): Client {
    return {
      id: row.id,
      code: row.code,
      name: row.name,
      type: clientTypeToUi(row.type),
      phone: row.phone || row.mobile || '',
      sellerId: row.assigned_user_id || '',
    }
  },
  prospect(row: any): Prospect {
    return {
      id: row.id,
      name: row.name,
      stage: row.source || 'Nuevo',
      projectId: row.preferred_project_id || '',
      value: Number(row.preferred_budget ?? 0),
    }
  },
  seller(row: any): Seller {
    return {
      id: row.id,
      name: row.full_name,
      role: row.position === 'Broker' ? 'Broker' : row.position === 'Supervisor' ? 'Supervisor' : 'Vendedor',
      rate: row.position === 'Broker' ? 0.03 : row.position === 'Supervisor' ? 0.005 : 0.025,
    }
  },
  project(row: any): Project {
    return {
      id: row.id,
      name: row.name,
      stage: row.status === 'construction' ? 'Construccion' : row.status === 'presale' ? 'Preventa' : row.status === 'delivery' ? 'Entrega' : 'Planificacion',
      progress: row.status === 'closed' ? 100 : row.status === 'delivery' ? 85 : row.status === 'construction' ? 60 : row.status === 'presale' ? 35 : 10,
    }
  },
  unit(row: any): Unit {
    return {
      id: row.id,
      code: row.code,
      projectId: row.project_id,
      type: row.type || 'Apartamento',
      floor: row.floor || '',
      rooms: row.bedrooms ?? 0,
      price: Number(row.price ?? 0),
      status: unitStatusToUi(row.status),
    }
  },
  reservation(row: any): Reservation {
    return {
      id: row.id,
      number: row.reservation_number,
      clientId: row.client_id,
      unitId: row.unit_id,
      sellerId: row.seller_id || '',
      amount: Number(row.amount ?? 0),
      due: row.expires_at ? String(row.expires_at).slice(0, 10) : '',
      status: reservationStatusToUi(row.status),
    }
  },
  contract(row: any): Contract {
    return {
      id: row.id,
      number: row.contract_number,
      clientId: row.client_id,
      unitId: row.unit_id,
      reservationId: row.reservation_id,
      sellerId: row.seller_id || '',
      price: Number(row.price ?? 0),
      separation: Number(row.reservation_amount ?? 0),
      initial: Number(row.initial_amount ?? 0),
      installments: row.installment_count ?? 0,
      signed: Boolean(row.is_digitally_signed),
      pdfAttached: Boolean(row.pdf_document_id),
      status: contractStatusToUi(row.status),
      history: Array.isArray(row.signature_metadata?.history) ? row.signature_metadata.history : [],
    }
  },
  invoice(row: any): Invoice {
    return {
      id: row.id,
      number: row.invoice_number,
      contractId: row.contract_id || '',
      clientId: row.client_id,
      concept: conceptToUi(row.concept),
      due: row.due_date || '',
      total: Number(row.total ?? 0),
      paid: Number(row.paid_amount ?? 0),
      status: invoiceStatusToUi(row.status),
    }
  },
  payment(row: any): Payment {
    return {
      id: row.id,
      number: row.payment_number,
      clientId: row.client_id,
      invoiceId: row.invoice_id || '',
      amount: Number(row.amount ?? 0),
      method: row.method || 'Transferencia',
    }
  },
  reminder(row: any): Reminder {
    return {
      id: row.id,
      clientId: row.client_id || '',
      reason: row.title,
      date: row.remind_at ? String(row.remind_at).slice(0, 10) : '',
      status: row.status === 'sent' || row.status === 'completed' ? 'Enviado' : 'Pendiente',
    }
  },
  alert(row: any): Alert {
    return {
      id: row.id,
      type: row.type,
      detail: row.detail || row.title,
      priority: row.priority === 'high' || row.priority === 'critical' ? 'Alta' : row.priority === 'low' ? 'Baja' : 'Media',
    }
  },
}

export const toDb = {
  client(data: Pick<Client, 'code' | 'name' | 'type' | 'phone' | 'sellerId'>, companyId: string) {
    return {
      company_id: companyId,
      assigned_user_id: data.sellerId?.length > 10 ? data.sellerId : null,
      code: data.code,
      type: clientTypeToDb(data.type),
      name: data.name,
      phone: data.phone,
    }
  },
  project(data: Project, companyId: string) {
    return {
      company_id: companyId,
      code: data.id,
      name: data.name,
      status: data.stage === 'Construccion' ? 'construction' : data.stage === 'Preventa' ? 'presale' : data.stage === 'Entrega' ? 'delivery' : data.stage === 'Cerrado' ? 'closed' : 'planning',
      total_units: 0,
    }
  },
  unit(data: Unit, companyId: string) {
    return {
      company_id: companyId,
      project_id: data.projectId,
      code: data.code,
      type: data.type,
      floor: data.floor,
      bedrooms: data.rooms,
      price: data.price,
      status: unitStatusToDb(data.status),
    }
  },
  reservation(data: Reservation, projectId: string, companyId: string) {
    return {
      company_id: companyId,
      reservation_number: data.number,
      client_id: data.clientId,
      project_id: projectId,
      unit_id: data.unitId,
      seller_id: data.sellerId.length > 10 ? data.sellerId : null,
      amount: data.amount,
      expires_at: data.due || null,
      status: reservationStatusToDb(data.status),
    }
  },
  contract(data: Contract, projectId: string, companyId: string) {
    return {
      company_id: companyId,
      contract_number: data.number,
      client_id: data.clientId,
      project_id: projectId,
      unit_id: data.unitId,
      reservation_id: data.reservationId || null,
      seller_id: data.sellerId.length > 10 ? data.sellerId : null,
      price: data.price,
      reservation_amount: data.separation,
      initial_amount: data.initial,
      financed_amount: Math.max(data.price - data.separation - data.initial, 0),
      installment_count: data.installments,
      balance: Math.max(data.price - data.separation, 0),
      is_digitally_signed: data.signed,
      signature_metadata: { history: data.history },
      status: contractStatusToDb(data.status),
    }
  },
  invoice(data: Invoice, companyId: string, projectId?: string, unitId?: string) {
    return {
      company_id: companyId,
      invoice_number: data.number,
      client_id: data.clientId,
      contract_id: data.contractId || null,
      project_id: projectId || null,
      unit_id: unitId || null,
      issue_date: new Date().toISOString().slice(0, 10),
      due_date: data.due || null,
      concept: data.concept,
      subtotal: data.total,
      total: data.total,
      paid_amount: data.paid,
      status: invoiceStatusToDb(data.status),
    }
  },
  payment(data: Payment, companyId: string, contractId?: string) {
    return {
      company_id: companyId,
      payment_number: data.number,
      client_id: data.clientId,
      invoice_id: data.invoiceId || null,
      contract_id: contractId || null,
      amount: data.amount,
      method: 'bank_transfer',
      reference: data.method,
    }
  },
  prospect(data: Prospect, companyId: string) {
    return {
      company_id: companyId,
      code: data.id,
      type: 'prospect',
      name: data.name,
      source: data.stage,
      preferred_project_id: data.projectId || null,
      preferred_budget: data.value,
      is_active: true,
    }
  },
  reminder(data: Reminder, companyId: string) {
    return {
      company_id: companyId,
      client_id: data.clientId || null,
      title: data.reason,
      remind_at: data.date,
      status: data.status === 'Enviado' ? 'sent' : 'pending',
    }
  },
  alert(data: Alert, companyId: string) {
    return {
      company_id: companyId,
      type: data.type,
      title: data.type,
      detail: data.detail,
      priority: data.priority === 'Alta' ? 'high' : data.priority === 'Baja' ? 'low' : 'medium',
    }
  },
}

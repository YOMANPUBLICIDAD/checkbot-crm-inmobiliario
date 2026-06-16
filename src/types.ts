export type Client = {
  id: string
  code: string
  name: string
  type: 'Comprador' | 'Inversionista' | 'Empresa' | 'Broker'
  phone: string
  sellerId: string
}

export type Prospect = {
  id: string
  name: string
  stage: string
  clientId?: string
  projectId: string
  unitId?: string
  value: number
}

export type Project = {
  id: string
  name: string
  stage: string
  progress: number
}

export type Unit = {
  id: string
  code: string
  projectId: string
  type: string
  floor: string
  rooms: number
  price: number
  status: 'Disponible' | 'Reservada' | 'Vendida' | 'En contrato' | 'Entregada'
}

export type Reservation = {
  id: string
  number: string
  clientId: string
  unitId: string
  sellerId: string
  amount: number
  due: string
  status: 'Activa' | 'Vencida' | 'Convertida a contrato' | 'Cancelada'
}

export type Contract = {
  id: string
  number: string
  clientId: string
  unitId: string
  reservationId?: string
  sellerId: string
  price: number
  separation: number
  initial: number
  installments: number
  signed: boolean
  pdfAttached: boolean
  status: 'Borrador' | 'Activo' | 'En mora' | 'Completado'
  history: string[]
}

export type Invoice = {
  id: string
  number: string
  contractId: string
  clientId: string
  concept: 'Separacion' | 'Inicial' | 'Cuota' | 'Mora'
  due: string
  total: number
  paid: number
  status: 'Emitida' | 'Parcial' | 'Pagada' | 'Vencida'
}

export type Payment = {
  id: string
  number: string
  clientId: string
  invoiceId: string
  amount: number
  method: string
}

export type Seller = {
  id: string
  name: string
  role: 'Vendedor' | 'Broker' | 'Supervisor'
  rate: number
  supervisorId?: string
}

export type Reminder = {
  id: string
  clientId: string
  reason: string
  date: string
  status: 'Pendiente' | 'Enviado'
}

export type Alert = {
  id: string
  type: string
  detail: string
  priority: 'Alta' | 'Media' | 'Baja'
}

export const stages = ['Nuevo', 'Contactado', 'Calificado', 'Visita', 'Cotizacion', 'Reservado', 'Contrato']

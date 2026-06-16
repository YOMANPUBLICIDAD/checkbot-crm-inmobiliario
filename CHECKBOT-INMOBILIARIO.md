# CHECKBOT INMOBILIARIO

## 1. Vision general

CHECKBOT Inmobiliario sera un CRM contable y operativo especializado en el sector inmobiliario, preparado para gestionar el ciclo completo de una empresa desarrolladora, promotora, constructora, administradora, broker o grupo empresarial relacionado con bienes raices.

El sistema debe cubrir desde la captacion del prospecto hasta la venta, reserva, contrato, plan de pago, facturacion, cobranza, estado de cuenta, entrega de unidad, comisiones, reportes ejecutivos y automatizaciones.

Tambien podra manejar empresas de productos y servicios, punto de venta, inventario general, compras, gastos, cuentas por pagar, nomina y contabilidad basica. Sin embargo, el centro del producto sera inmobiliario: proyectos, unidades, apartamentos, contratos, planes de pago, cuentas por cobrar y cobranza.

## 2. Mision del sistema

La mision de CHECKBOT Inmobiliario es centralizar la operacion comercial, financiera, administrativa y contable de empresas inmobiliarias en una sola plataforma simple, moderna y automatizada.

Debe ayudar a:

- Vender mas rapido.
- Controlar unidades disponibles, reservadas, vendidas y entregadas.
- Evitar perdida de prospectos.
- Organizar contratos y documentos.
- Automatizar facturacion y cobranza.
- Dar visibilidad real a gerencia.
- Reducir errores administrativos.
- Medir rendimiento de vendedores, distribuidores, brokers y proyectos.
- Mantener control de caja, cuentas por cobrar, cuentas por pagar, gastos y comisiones.

## 3. Principios del producto

- El sistema no debe ser un CRM generico con un modulo inmobiliario agregado. Debe sentirse inmobiliario desde el dashboard.
- Las unidades inmobiliarias no son simples productos. Una unidad pertenece a un proyecto, tiene estado, precio, reserva, contrato, plan de pago, facturas, pagos, documentos y entrega.
- La facturacion debe soportar comercio general, pero su flujo principal debe estar optimizado para separacion, inicial, cuotas, financiamiento, mantenimiento y cargos legales.
- El dashboard debe priorizar ventas inmobiliarias, cobros, mora, proyectos y unidades.
- El sistema debe ser multiempresa desde el inicio.
- Todas las operaciones importantes deben dejar historial y auditoria.
- La interfaz debe ser profesional, clara, rapida y util para escritorio y movil.

## 4. Referencia funcional AQ CRM

Las capturas de AQ CRM sirven como referencia de estructura administrativa y visual:

- Dashboard ejecutivo.
- KPIs.
- Salud de empresa.
- CEO Insights.
- Asistente IA.
- Clientes.
- Prospectos.
- Embudo de ventas.
- Cotizaciones.
- Punto de venta.
- Facturacion con NCF dominicano.
- Cuentas por cobrar.
- Cuentas por pagar.
- Gastos.
- Contabilidad.
- Inventario.
- Proveedores.
- Compras.
- Nomina.
- Comisiones.
- Roles y permisos.

La decision de producto es tomar esa base y reforzarla con el nucleo inmobiliario:

- Proyectos.
- Unidades.
- Apartamentos.
- Disponibilidad.
- Reservas.
- Contratos.
- Planes de pago.
- Estado de cuenta por cliente, contrato y unidad.
- Control de mora.
- Entrega de inmueble.
- Brokers, distribuidores y referidores.
- Comisiones inmobiliarias.
- Portal de cliente.

## 5. Arquitectura tecnica completa

### 5.1 Stack recomendado

- Frontend: React + Vite.
- Lenguaje: TypeScript.
- Estilos: Tailwind CSS.
- Backend principal: Supabase.
- Base de datos: PostgreSQL en Supabase.
- Autenticacion: Supabase Auth.
- Archivos: Supabase Storage.
- Seguridad: Row Level Security de Supabase.
- Deploy frontend: Netlify.
- Versionamiento: GitHub.
- Editor principal: VS Code.
- Asistencia de codigo: Codex.
- Apoyo de producto y analisis: Claude, Cursor, Windsurf o Antigravity cuando convenga.

### 5.2 Capas del sistema

- Capa de presentacion: pantallas, formularios, tablas, dashboard, kanban, reportes y portal.
- Capa de estado: datos de usuario, empresa activa, permisos, filtros y cache local.
- Capa de servicios: clientes Supabase, consultas, validaciones, generacion de numeros y acciones de negocio.
- Capa de datos: tablas PostgreSQL, vistas, funciones, triggers y politicas RLS.
- Capa de archivos: documentos legales, recibos, facturas, comprobantes, contratos, identificaciones y anexos.
- Capa de automatizaciones: recordatorios, alertas, generacion de facturas, actualizacion de mora, notificaciones y tareas.
- Capa de inteligencia: asistente IA, resumen ejecutivo, riesgos, recomendaciones y analisis de cobranza.

### 5.3 Estructura sugerida de frontend

```text
src/
  app/
    App.tsx
    routes.tsx
    providers.tsx
  components/
    layout/
    ui/
    dashboard/
    tables/
    forms/
    charts/
    assistant/
  modules/
    auth/
    dashboard/
    clients/
    prospects/
    projects/
    units/
    quotations/
    reservations/
    contracts/
    payment-plans/
    invoices/
    payments/
    receivables/
    statements/
    commissions/
    inventory/
    purchases/
    expenses/
    payroll/
    reports/
    settings/
  lib/
    supabase.ts
    permissions.ts
    formatting.ts
    validators.ts
  types/
    database.ts
    domain.ts
  data/
    mock-data.ts
```

### 5.4 Variables de entorno

```text
VITE_SUPABASE_URL=
VITE_SUPABASE_ANON_KEY=
VITE_APP_NAME=CHECKBOT INMOBILIARIO
VITE_DEFAULT_CURRENCY=DOP
```

## 6. Modulos generales del sistema

### 6.1 Dashboard / Master ejecutivo

El Master Ejecutivo es el centro de control gerencial.

Debe mostrar:

- Ventas del mes.
- Reservas del mes.
- Contratos firmados.
- Ingresos del mes.
- Cobros pendientes.
- Facturas vencidas.
- Mora total.
- Mora por proyecto.
- Cobros proyectados.
- Flujo de caja proyectado.
- Unidades disponibles.
- Unidades reservadas.
- Unidades vendidas.
- Unidades entregadas.
- Comisiones pendientes.
- Ranking de vendedores.
- Ranking de distribuidores o brokers.
- Salud de empresa.
- Salud por proyecto.
- Riesgos detectados.
- Clientes en riesgo.
- Recomendaciones de IA.

### 6.2 Clientes

Gestiona personas y empresas relacionadas con ventas, contratos y cobranza.

Tipos de cliente:

- Prospecto.
- Comprador.
- Propietario.
- Inversionista.
- Empresa.
- Broker.
- Distribuidor.
- Referidor.

Campos principales:

- Nombre o razon social.
- Cedula, pasaporte o RNC.
- Telefono.
- Correo.
- Direccion.
- Ciudad.
- Pais.
- Estado.
- Fuente.
- Vendedor asignado.
- Broker o distribuidor asociado.
- Preferencias de compra.
- Documentos.
- Historial de actividad.

### 6.3 Prospectos y embudo de ventas

Etapas recomendadas:

- Nuevo.
- Contactado.
- Calificado.
- Visita agendada.
- Visitado.
- Cotizacion enviada.
- Reserva pendiente.
- Reservado.
- Contrato en proceso.
- Ganado.
- Perdido.

Cada prospecto debe permitir:

- Registrar actividades.
- Programar tareas.
- Asociar proyecto de interes.
- Asociar unidad de interes.
- Crear cotizacion.
- Convertir a reserva.
- Convertir a cliente comprador.

### 6.4 Cotizaciones

La cotizacion debe estar orientada a unidades inmobiliarias.

Debe incluir:

- Cliente o prospecto.
- Proyecto.
- Unidad.
- Precio de lista.
- Descuento.
- Precio negociado.
- Separacion.
- Inicial.
- Financiamiento.
- Plan de cuotas sugerido.
- Validez.
- Estado.
- Version.
- Vendedor.
- Broker o distribuidor.
- Conversion a reserva o contrato.

Estados:

- Borrador.
- Enviada.
- Aceptada.
- Rechazada.
- Vencida.
- Convertida.
- Anulada.

### 6.5 Punto de venta

Modulo complementario para ventas rapidas.

Usos:

- Servicios legales.
- Servicios administrativos.
- Mantenimiento.
- Productos o servicios adicionales.
- Empresas del grupo con venta de productos.

El POS no debe reemplazar contratos ni planes de pago inmobiliarios.

### 6.6 Facturacion general

Debe soportar facturacion comun y facturacion inmobiliaria.

Incluye:

- Numeracion de facturas.
- NCF dominicano.
- Tipos de comprobante.
- Items.
- Impuestos.
- Descuentos.
- Pagos parciales.
- Notas de credito.
- Anulaciones.
- Recibos.

### 6.7 Cuentas por cobrar

Debe mostrar:

- Balance pendiente.
- Facturas vencidas.
- Facturas por vencer.
- Mora.
- Dias de atraso.
- Promesas de pago.
- Cobros proyectados.
- Balance por cliente.
- Balance por contrato.
- Balance por unidad.
- Balance por proyecto.

### 6.8 Cuentas por pagar y gastos

Debe manejar obligaciones de la empresa:

- Proveedores.
- Compras.
- Facturas recibidas.
- Gastos administrativos.
- Gastos de obra.
- Gastos legales.
- Gastos comerciales.
- Pagos a proveedores.
- Cuentas vencidas.

### 6.9 Inventario general

Separado del inventario inmobiliario.

Incluye:

- Productos.
- Servicios.
- Categorias.
- SKU.
- Existencias.
- Movimientos.
- Compras.
- Alertas de stock.

### 6.10 Nomina

Modulo administrativo para:

- Empleados.
- Periodos de nomina.
- Sueldos.
- Bonificaciones.
- Deducciones.
- Estado de pago.
- Historial.

### 6.11 Asistente IA

Debe ayudar con:

- Resumen ejecutivo.
- Analisis de ventas.
- Analisis de cobranza.
- Clientes en riesgo.
- Proyectos con baja conversion.
- Unidades con baja rotacion.
- Recomendaciones de seguimiento.
- Resumen de estado de cuenta.
- Explicacion de indicadores.

## 7. Modulos especificos inmobiliarios

### 7.1 Proyectos inmobiliarios

Cada proyecto debe tener:

- Nombre.
- Codigo.
- Tipo: residencial, comercial, mixto, turistico, lotificacion.
- Ubicacion.
- Desarrollador.
- Constructora.
- Estado: planificacion, preventa, construccion, entrega, cerrado.
- Fecha de inicio.
- Fecha estimada de entrega.
- Moneda.
- Cantidad de unidades.
- Politicas de separacion.
- Politicas de inicial.
- Politicas de financiamiento.
- Gastos legales.
- Documentos.
- Presupuesto.
- Costos.
- Ventas.
- Cobros.
- Rentabilidad.

### 7.2 Gestion de unidades

Cada unidad debe manejarse individualmente.

Tipos:

- Apartamento.
- Casa.
- Villa.
- Solar.
- Local.
- Oficina.
- Penthouse.
- Parqueo.
- Deposito.

Campos:

- Proyecto.
- Codigo de unidad.
- Torre.
- Bloque.
- Nivel.
- Manzana.
- Numero.
- Tipo.
- Metros cuadrados.
- Habitaciones.
- Banos.
- Parqueos.
- Precio de lista.
- Precio minimo autorizado.
- Moneda.
- Estado.
- Cliente reservado.
- Cliente comprador.
- Contrato activo.
- Documentos.

Estados de unidad:

- Disponible.
- Bloqueada.
- En negociacion.
- Reservada.
- Vendida.
- En contrato.
- Pagada.
- Entregada.
- Cancelada.

### 7.3 Modulo de apartamentos

Debe ser una vista especializada de unidades.

Debe permitir:

- Ver apartamentos por torre.
- Ver apartamentos por nivel.
- Ver disponibilidad visual.
- Filtrar por habitaciones, precio, metros, estado y parqueos.
- Comparar apartamentos.
- Crear cotizacion desde un apartamento.
- Reservar apartamento.
- Asociar contrato.
- Ver balance del comprador.

### 7.4 Disponibilidad inmobiliaria

Vista tipo tablero o matriz para gerencia y ventas.

Debe mostrar:

- Proyecto.
- Torre o bloque.
- Nivel o manzana.
- Unidad.
- Precio.
- Estado.
- Cliente.
- Vendedor.
- Fecha de reserva.
- Fecha de vencimiento de reserva.

### 7.5 Reservas

La reserva bloquea temporalmente una unidad para un cliente.

Debe incluir:

- Cliente.
- Proyecto.
- Unidad.
- Vendedor.
- Broker o distribuidor.
- Fecha de reserva.
- Fecha limite.
- Monto de reserva.
- Metodo de pago.
- Comprobante.
- Estado.
- Condiciones.

Estados:

- Pendiente de pago.
- Activa.
- Vencida.
- Convertida a contrato.
- Cancelada.
- Reembolsada.

### 7.6 Contratos

El contrato formaliza la venta.

Debe incluir:

- Numero de contrato.
- Cliente.
- Proyecto.
- Unidad.
- Reserva asociada.
- Fecha de firma.
- Precio final.
- Separacion aplicada.
- Inicial acordado.
- Balance financiado.
- Plazo.
- Tasa si aplica.
- Plan de pagos.
- Documentos.
- Estado.

Estados:

- Borrador.
- En revision.
- Pendiente de firma.
- Firmado.
- Activo.
- En mora.
- Cancelado.
- Completado.
- Entregado.

### 7.7 Planes de pago

El plan de pago define la cobranza del contrato.

Tipos de conceptos:

- Separacion.
- Inicial.
- Cuotas de inicial.
- Financiamiento.
- Contra entrega.
- Mantenimiento.
- Gastos legales.
- Penalidades.
- Abonos extraordinarios.

Cada cuota debe incluir:

- Numero.
- Concepto.
- Fecha de vencimiento.
- Monto.
- Moneda.
- Factura asociada.
- Balance.
- Estado.

Estados:

- Pendiente.
- Facturada.
- Pagada.
- Parcial.
- Vencida.
- Reprogramada.
- Anulada.

### 7.8 Estado de cuenta y acuerdo de credito

Este modulo muestra la relacion financiera completa entre cliente, contrato y unidad.

Debe incluir:

- Cliente.
- Proyecto.
- Unidad.
- Contrato.
- Precio pactado.
- Separacion.
- Inicial.
- Total financiado.
- Total facturado.
- Total pagado.
- Balance pendiente.
- Balance vencido.
- Proximas cuotas.
- Historial de pagos.
- Facturas.
- Recibos.
- Mora acumulada.
- Acuerdos de pago.
- Reestructuraciones.
- Promesas de pago.
- Documentos.

El acuerdo de credito debe permitir:

- Registrar condiciones aprobadas.
- Definir fechas y montos.
- Reprogramar cuotas.
- Registrar autorizaciones.
- Mantener historial de cambios.
- Imprimir o exportar el acuerdo.

### 7.9 Entrega de unidad

Debe controlar la entrega final.

Requisitos:

- Contrato firmado.
- Balance validado.
- Documentos completos.
- Acta de entrega.
- Checklist.
- Fecha de entrega.
- Responsable.
- Observaciones.
- Evidencias o fotos.

Estados:

- Pendiente.
- En revision.
- Lista para entrega.
- Entregada.
- Observada.

### 7.10 Documentos legales

Debe manejar:

- Cedula o pasaporte.
- RNC.
- Contrato.
- Anexos.
- Recibos.
- Facturas.
- Comprobantes.
- Actas.
- Poderes.
- Cartas.
- Acuerdos de credito.
- Documentos KYC.

## 8. Comisiones

### 8.1 Comisiones de vendedores

Se calculan por:

- Proyecto.
- Unidad.
- Vendedor.
- Porcentaje.
- Monto fijo.
- Estado del contrato.
- Cobro recibido.
- Politica de pago.

Estados:

- Generada.
- Pendiente.
- Aprobada.
- Pagada.
- Retenida.
- Anulada.

Reglas posibles:

- Pagar al firmar contrato.
- Pagar al cobrar separacion.
- Pagar al completar inicial.
- Pagar por porcentaje de cobro.
- Pagar en varias etapas.

### 8.2 Comisiones de distribuidores, brokers y referidores

Debe permitir:

- Registrar broker.
- Asociar broker a cliente, cotizacion, reserva o contrato.
- Definir porcentaje por proyecto.
- Definir porcentaje por unidad.
- Manejar comision compartida.
- Aprobar comision.
- Pagar comision.
- Emitir reporte.

## 9. Flujos principales

### 9.1 Flujo de ventas

1. Se registra prospecto.
2. Se asigna vendedor.
3. Se identifica proyecto de interes.
4. Se identifican unidades disponibles.
5. Se agenda visita o llamada.
6. Se crea cotizacion.
7. Se da seguimiento.
8. El prospecto acepta.
9. Se genera reserva.
10. Se recibe separacion.
11. Se prepara contrato.
12. Se firma contrato.
13. Se genera plan de pago.
14. Se activa cobranza.

### 9.2 Flujo de reserva

1. Vendedor selecciona cliente.
2. Selecciona proyecto y unidad.
3. Sistema valida disponibilidad.
4. Se define monto de reserva.
5. Se define fecha limite.
6. Se registra pago o promesa de pago.
7. Unidad pasa a reservada.
8. Sistema genera recibo.
9. Sistema crea alerta de vencimiento.
10. Si se firma contrato, reserva pasa a convertida.
11. Si vence, unidad vuelve a disponible o queda en revision.

### 9.3 Flujo de contrato

1. Se toma una reserva activa o cotizacion aceptada.
2. Se valida cliente y documentos.
3. Se confirma precio final.
4. Se registra separacion aplicada.
5. Se define inicial.
6. Se define financiamiento.
7. Se genera plan de pagos.
8. Legal revisa documentos.
9. Cliente firma.
10. Contrato queda activo.
11. Unidad pasa a vendida o en contrato.
12. Se activan facturas y cobranza.

### 9.4 Flujo de facturacion

1. Sistema recibe un evento: reserva, contrato, cuota vencida, mantenimiento o cargo adicional.
2. Se genera factura o borrador.
3. Se asigna numero de factura.
4. Se asigna NCF si aplica.
5. Se vincula a cliente, proyecto, unidad y contrato.
6. Se emite factura.
7. Se actualiza cuenta por cobrar.
8. Si se registra pago, se actualiza balance.
9. Si queda balance pendiente, factura queda parcial.
10. Si se paga completa, queda pagada.
11. Si pasa la fecha de vencimiento, queda vencida.

### 9.5 Flujo de cobranza

1. Sistema identifica facturas pendientes.
2. Clasifica por por vencer, vencidas y mora.
3. Genera lista de seguimiento.
4. Asigna responsable de cobranza.
5. Registra llamada, WhatsApp, correo o visita.
6. Registra promesa de pago.
7. Genera recordatorio.
8. Recibe pago.
9. Aplica pago a factura o varias facturas.
10. Genera recibo.
11. Actualiza estado de cuenta.
12. Escala a gerencia o legal si hay mora critica.

### 9.6 Flujo de estado de cuenta

1. Usuario selecciona cliente, contrato o unidad.
2. Sistema muestra precio pactado.
3. Sistema muestra plan de pagos.
4. Sistema muestra facturas emitidas.
5. Sistema muestra pagos aplicados.
6. Sistema calcula balance.
7. Sistema calcula mora.
8. Usuario exporta PDF o Excel.
9. Sistema registra historial de envio.

### 9.7 Flujo de entrega

1. Contrato esta activo o completado.
2. Se valida balance.
3. Se validan documentos.
4. Se crea checklist de entrega.
5. Se agenda fecha.
6. Se registra acta.
7. Se adjuntan evidencias.
8. Unidad pasa a entregada.
9. Cliente recibe documentos.

## 10. Roles y permisos

### 10.1 Roles iniciales

- Super administrador: controla todo el sistema y todas las empresas.
- Administrador de empresa: controla la empresa activa.
- Gerencia: ve dashboard, reportes, ventas, cobros, proyectos y aprobaciones.
- Ventas: gestiona prospectos, clientes, cotizaciones, reservas y seguimiento.
- Supervisor de ventas: ve equipo, pipeline, comisiones y rendimiento.
- Contabilidad: gestiona facturas, pagos, cuentas por cobrar, cuentas por pagar, gastos y reportes.
- Cobranza: gestiona seguimiento, promesas, mora y recibos.
- Legal: gestiona contratos, documentos, aprobaciones y entrega.
- Operaciones: gestiona proyectos, unidades, inventario y entrega.
- Recursos humanos: gestiona nomina.
- Broker externo: ve sus clientes, reservas, contratos y comisiones.
- Cliente externo: ve estado de cuenta, facturas, pagos, documentos y notificaciones.

### 10.2 Permisos clave

- Ver dashboard.
- Ver reportes ejecutivos.
- Crear cliente.
- Editar cliente.
- Eliminar cliente.
- Crear proyecto.
- Editar proyecto.
- Crear unidad.
- Cambiar estado de unidad.
- Crear cotizacion.
- Aprobar descuento.
- Crear reserva.
- Cancelar reserva.
- Crear contrato.
- Aprobar contrato.
- Crear plan de pago.
- Reprogramar cuota.
- Emitir factura.
- Anular factura.
- Registrar pago.
- Anular pago.
- Ver cuentas por cobrar.
- Gestionar mora.
- Ver comisiones.
- Aprobar comisiones.
- Pagar comisiones.
- Gestionar usuarios.
- Gestionar configuracion.

## 11. Base de datos Supabase

Todas las tablas principales deben tener:

- id uuid primary key.
- company_id uuid.
- created_at timestamp.
- updated_at timestamp.
- created_by uuid.
- updated_by uuid.
- status text cuando aplique.

### 11.1 Tablas de administracion

- companies: empresas.
- user_profiles: perfil de usuarios.
- roles: roles.
- permissions: permisos.
- role_permissions: permisos por rol.
- user_roles: roles por usuario.
- audit_logs: historial de acciones.
- settings: configuracion por empresa.

### 11.2 Tablas comerciales

- clients: clientes.
- prospects: prospectos.
- prospect_stages: etapas del embudo.
- activities: llamadas, reuniones, correos, visitas y tareas.
- notes: notas.
- quotations: cotizaciones.
- quotation_items: detalle de cotizacion.
- reservations: reservas.

### 11.3 Tablas inmobiliarias

- projects: proyectos.
- project_phases: etapas del proyecto.
- units: unidades.
- unit_types: tipos de unidad.
- unit_status_history: historial de estado de unidad.
- apartment_details: datos especificos de apartamentos.
- availability_snapshots: cortes de disponibilidad.
- contracts: contratos.
- contract_documents: documentos del contrato.
- payment_plans: planes de pago.
- payment_plan_installments: cuotas del plan.
- handovers: entregas.
- handover_checklist_items: checklist de entrega.

### 11.4 Tablas de facturacion y cobros

- invoices: facturas.
- invoice_items: items de factura.
- ncf_sequences: secuencias NCF.
- payments: pagos.
- payment_allocations: aplicacion de pagos a facturas.
- receipts: recibos.
- credit_agreements: acuerdos de credito.
- credit_agreement_installments: cuotas reestructuradas.
- collection_actions: acciones de cobranza.
- payment_promises: promesas de pago.

### 11.5 Tablas financieras y operativas

- products: productos.
- services: servicios.
- inventory_movements: movimientos de inventario.
- suppliers: proveedores.
- purchases: compras.
- purchase_items: detalle de compras.
- expenses: gastos.
- accounts_payable: cuentas por pagar.
- chart_of_accounts: catalogo contable.
- journal_entries: asientos contables.
- journal_entry_lines: lineas contables.
- payrolls: nominas.
- payroll_items: detalle de nomina.

### 11.6 Tablas de comisiones

- sellers: vendedores.
- brokers: brokers.
- distributors: distribuidores.
- commission_rules: reglas de comision.
- commissions: comisiones.
- commission_payments: pagos de comisiones.

### 11.7 Tablas de documentos y portal

- documents: documentos.
- document_types: tipos de documento.
- client_portal_access: acceso de clientes.
- notifications: notificaciones.
- automation_rules: reglas de automatizacion.
- automation_runs: ejecuciones de automatizaciones.

### 11.8 Vistas recomendadas

- v_dashboard_executive.
- v_project_health.
- v_unit_availability.
- v_accounts_receivable.
- v_overdue_invoices.
- v_client_statement.
- v_contract_balance.
- v_sales_pipeline.
- v_commissions_pending.
- v_cashflow_projection.

### 11.9 Funciones y triggers recomendados

- get_next_invoice_number(company_id).
- get_next_ncf(company_id, ncf_type).
- update_invoice_balance().
- update_contract_balance().
- update_unit_status_on_reservation().
- update_unit_status_on_contract().
- release_expired_reservations().
- generate_installment_invoices().
- calculate_late_fees().
- calculate_commissions().
- log_audit_event().

### 11.10 Seguridad RLS

Reglas:

- Cada usuario solo ve datos de su company_id.
- Super administrador puede ver todas las empresas.
- Broker externo solo ve clientes, reservas, contratos y comisiones asociadas.
- Cliente externo solo ve sus propios contratos, facturas, pagos, recibos y documentos.
- Acciones sensibles requieren permisos especificos.

## 12. Automatizaciones

Automatizaciones prioritarias:

- Vencer reservas automaticamente.
- Alertar reservas por vencer.
- Generar facturas de cuotas.
- Marcar facturas vencidas.
- Calcular mora.
- Alertar clientes en atraso.
- Crear tareas de cobranza.
- Recordar promesas de pago.
- Generar comisiones segun regla.
- Alertar unidades bloqueadas demasiado tiempo.
- Alertar contratos pendientes de firma.
- Alertar documentos faltantes.
- Recordar entregas programadas.
- Enviar estado de cuenta mensual.
- Generar resumen ejecutivo semanal.

Canales futuros:

- Correo.
- WhatsApp.
- SMS.
- Notificaciones internas.
- Portal de cliente.

## 13. Reportes

Reportes ejecutivos:

- Ventas por proyecto.
- Ventas por vendedor.
- Ventas por broker.
- Reservas por periodo.
- Contratos firmados.
- Unidades disponibles.
- Unidades reservadas.
- Unidades vendidas.
- Unidades entregadas.
- Cobros por proyecto.
- Mora por proyecto.
- Cuentas por cobrar.
- Facturas vencidas.
- Flujo de caja.
- Comisiones pendientes.
- Rentabilidad por proyecto.
- Salud de empresa.

Reportes operativos:

- Prospectos por etapa.
- Actividades por vendedor.
- Cotizaciones enviadas.
- Reservas vencidas.
- Documentos pendientes.
- Entregas pendientes.
- Pagos recibidos.
- Promesas de pago.
- Gastos.
- Cuentas por pagar.
- Nomina.

## 14. Menu recomendado

Principal:

- Dashboard
- Master Ejecutivo
- Asistente IA
- Alertas

Comercial:

- Clientes
- Prospectos
- Embudo
- Cotizaciones
- Reservas
- Agenda

Inmobiliaria:

- Proyectos
- Unidades
- Apartamentos
- Disponibilidad
- Contratos
- Planes de pago
- Entregas
- Documentos

Facturacion y cobros:

- Facturas
- Pagos
- Recibos
- Cuentas por cobrar
- Estado de cuenta
- Acuerdos de credito
- NCF / Comprobantes

Operaciones:

- Productos y servicios
- Punto de venta
- Inventario
- Proveedores
- Compras

Finanzas:

- Cuentas por pagar
- Gastos
- Contabilidad
- Flujo de caja
- Reportes

Administracion:

- Nomina
- Comisiones
- Vendedores
- Brokers
- Distribuidores
- Usuarios
- Roles y permisos
- Empresa
- Configuracion
- Automatizaciones

## 15. Pantallas prioritarias

Primera version:

1. Login.
2. Dashboard / Master Ejecutivo.
3. Clientes.
4. Prospectos / embudo.
5. Proyectos.
6. Unidades.
7. Apartamentos.
8. Disponibilidad.
9. Cotizaciones.
10. Reservas.
11. Contratos.
12. Planes de pago.
13. Facturas.
14. Pagos.
15. Cuentas por cobrar.
16. Estado de cuenta.
17. Comisiones.
18. Reportes.
19. Configuracion.

Segunda version:

- Portal de cliente.
- Legal y documentos avanzados.
- Entregas.
- Compras y proveedores.
- Gastos.
- Cuentas por pagar.
- POS.
- Inventario general.
- Nomina.
- Automatizaciones avanzadas.
- Asistente IA conectado a datos reales.

## 16. Diseno visual

El sistema debe verse como una herramienta profesional de trabajo diario.

Lineamientos:

- Menu lateral fijo en escritorio.
- Menu colapsable en movil.
- Barra superior con busqueda, empresa activa y usuario.
- Tarjetas de KPI para dashboard.
- Tablas densas y limpias para contabilidad.
- Filtros por proyecto, cliente, unidad, vendedor, estado y fecha.
- Formularios por secciones.
- Estados visuales claros.
- Graficos solo cuando ayuden a decidir.
- Botones principales visibles.
- Interfaz sobria, moderna y rapida.

Paleta sugerida:

- Primario: violeta/azul.
- Exito: verde.
- Riesgo: rojo.
- Advertencia: ambar.
- Fondo: gris claro.
- Texto: gris oscuro.
- Tarjetas: blanco.

## 17. Orden de desarrollo recomendado

Fase 1: Base navegable.

- Crear proyecto frontend.
- Crear layout.
- Crear menu.
- Crear dashboard.
- Crear datos de ejemplo.
- Crear pantallas principales.

Fase 2: Nucleo inmobiliario.

- Proyectos.
- Unidades.
- Apartamentos.
- Disponibilidad.
- Clientes.
- Prospectos.
- Cotizaciones.
- Reservas.

Fase 3: Contratos y cobranza.

- Contratos.
- Planes de pago.
- Facturas.
- Pagos.
- Recibos.
- Cuentas por cobrar.
- Estado de cuenta.
- Acuerdos de credito.

Fase 4: Finanzas y administracion.

- Gastos.
- Cuentas por pagar.
- Comisiones.
- Compras.
- Proveedores.
- Contabilidad basica.
- Nomina.

Fase 5: Automatizacion e IA.

- Alertas.
- Facturas automaticas.
- Mora.
- Promesas de pago.
- Resumen ejecutivo.
- Recomendaciones IA.
- Portal de cliente.

## 18. Criterios de exito

El sistema se considerara funcional cuando permita:

- Registrar clientes y prospectos.
- Gestionar pipeline comercial.
- Crear proyectos.
- Crear unidades y apartamentos.
- Ver disponibilidad.
- Cotizar una unidad.
- Reservar una unidad.
- Convertir reserva a contrato.
- Crear plan de pagos.
- Facturar separacion, inicial y cuotas.
- Registrar pagos parciales y completos.
- Ver estado de cuenta por cliente, contrato y unidad.
- Gestionar mora.
- Generar comisiones.
- Ver dashboard ejecutivo.
- Controlar roles y permisos.
- Mantener datos por empresa.
- Generar reportes basicos.

## 19. Reglas para no desviarse

- No convertir CHECKBOT Inmobiliario en una copia generica de AQ CRM.
- No hacer del POS el centro del sistema.
- No tratar apartamentos ni unidades como productos comunes.
- No dejar planes de pago para el final.
- No facturar contratos inmobiliarios como una sola venta simple.
- No construir solo para movil.
- No permitir cambios de estado sin historial.
- No permitir operaciones financieras sin auditoria.
- No mezclar inventario inmobiliario con inventario general.

## 20. Prompt base para Codex, Cursor o Windsurf

```text
Estamos construyendo CHECKBOT Inmobiliario, un CRM contable especializado en el sector inmobiliario. Usa CHECKBOT-INMOBILIARIO.md como fuente principal. El sistema debe priorizar proyectos, unidades, apartamentos, disponibilidad, prospectos, cotizaciones, reservas, contratos, planes de pago, facturacion, pagos, cuentas por cobrar, estado de cuenta, acuerdos de credito, comisiones, master ejecutivo y automatizaciones. Puede incluir POS, inventario general, compras, gastos, nomina y contabilidad como modulos complementarios. No trates las unidades inmobiliarias como productos simples. Mantén una interfaz profesional, operativa, clara y multiempresa con Supabase.
```

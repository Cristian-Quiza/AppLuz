-- Supabase/PostgreSQL migration for monthly billing aligned with Excel logic.

create table if not exists configuracion_periodos (
  id bigserial primary key,
  periodo text not null,
  anio int not null,
  mes int not null check (mes between 1 and 12),
  fecha_inicio date,
  fecha_fin date,
  limite_subsidio numeric(10,2) not null default 184,
  tarifa_subsidiada numeric(14,4) not null,
  tarifa_plena numeric(14,4) not null,
  activo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz
);

create unique index if not exists ux_configuracion_periodos_anio_mes
  on configuracion_periodos(anio, mes);

create table if not exists propietarios (
  id bigserial primary key,
  cedula text not null unique,
  nombre text not null,
  celular text,
  created_at timestamptz not null default now()
);

create table if not exists casas (
  id bigserial primary key,
  codigo_casa text not null unique,
  direccion text,
  activa boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists casa_propietario_periodos (
  id bigserial primary key,
  casa_id bigint not null references casas(id) on delete cascade,
  propietario_id bigint not null references propietarios(id) on delete cascade,
  periodo_id bigint not null references configuracion_periodos(id) on delete cascade,
  cargos_fijos_total numeric(14,2) not null default 0,
  cargos_fijos_detalle jsonb not null default '{}'::jsonb,
  activo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz
);

create unique index if not exists ux_casa_propietario_periodo
  on casa_propietario_periodos(casa_id, propietario_id, periodo_id);

create table if not exists lecturas_periodo (
  id bigserial primary key,
  periodo_id bigint not null references configuracion_periodos(id) on delete cascade,
  casa_id bigint not null references casas(id) on delete cascade,
  propietario_id bigint not null references propietarios(id) on delete cascade,
  lectura_anterior numeric(14,2) not null default 0,
  lectura_actual numeric(14,2),
  consumo_total numeric(14,2) not null default 0,
  consumo_con_subsidio numeric(14,2) not null default 0,
  consumo_sin_subsidio numeric(14,2) not null default 0,
  valor_subsidiado numeric(14,2) not null default 0,
  valor_sin_subsidio numeric(14,2) not null default 0,
  cargos_fijos_total numeric(14,2) not null default 0,
  total_cobrar numeric(14,2) not null default 0,
  estado text not null default 'DEBE',
  created_at timestamptz not null default now(),
  updated_at timestamptz
);

create unique index if not exists ux_lecturas_periodo_casa_prop
  on lecturas_periodo(periodo_id, casa_id, propietario_id);

create table if not exists pagos_periodo (
  id bigserial primary key,
  cedula text not null,
  periodo_id bigint references configuracion_periodos(id),
  anio int not null,
  mes int not null check (mes between 1 and 12),
  abono numeric(14,2) not null,
  pin text,
  fecha_recaudo timestamptz,
  cuenta text,
  created_at timestamptz not null default now()
);

create index if not exists idx_pagos_periodo_cedula_anio_mes
  on pagos_periodo(cedula, anio, mes);


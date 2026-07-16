--
-- PostgreSQL database dump
--

\restrict gXr6cNUUclBhPvxa4eetQfDLKg8JYVKmtf57N02rq40b9u00sAPPebT9GgjGrpn

-- Dumped from database version 17.6
-- Dumped by pg_dump version 17.9

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA public;


--
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA public IS 'standard public schema';


--
-- Name: estadofacturaenum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.estadofacturaenum AS ENUM (
    'PENDIENTE',
    'PAGADA',
    'PARCIAL',
    'VENCIDA',
    'ANULADA',
    'CORREGIDA'
);


--
-- Name: roleenum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.roleenum AS ENUM (
    'SUPER_ADMIN',
    'EDITOR',
    'LECTOR',
    'CLIENTE',
    'cliente'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: configuraciones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.configuraciones (
    id integer NOT NULL,
    clave character varying(100) NOT NULL,
    valor text,
    descripcion character varying(500),
    anio integer NOT NULL,
    periodo_mes character varying(2),
    periodo_corte character varying(50),
    activa boolean,
    fecha_inicio timestamp with time zone DEFAULT now(),
    fecha_fin timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone
);


--
-- Name: configuraciones_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.configuraciones_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: configuraciones_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.configuraciones_id_seq OWNED BY public.configuraciones.id;


--
-- Name: facturacion_mensual; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.facturacion_mensual (
    id integer NOT NULL,
    factura_id integer NOT NULL,
    vivienda_id integer NOT NULL,
    ano_cobro integer NOT NULL,
    mes_cobro integer NOT NULL,
    ano_consumo integer NOT NULL,
    mes_consumo integer NOT NULL,
    casa character varying(50) NOT NULL,
    nombre character varying(255) NOT NULL,
    cedula character varying(20),
    lectura_anterior double precision,
    lectura_actual double precision,
    consumo_kwh double precision,
    consumo_subsidio double precision,
    consumo_sin_subsidio double precision,
    valor_subsidio double precision,
    valor_sin_subsidio double precision,
    toma_lectura double precision,
    alumbrado double precision,
    seguridad double precision,
    administracion double precision,
    subtotal double precision,
    descuento_porcentaje double precision,
    valor_descuento double precision,
    total_a_pagar double precision,
    pago double precision,
    saldo double precision,
    estado character varying(30),
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone
);


--
-- Name: facturacion_mensual_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.facturacion_mensual_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: facturacion_mensual_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.facturacion_mensual_id_seq OWNED BY public.facturacion_mensual.id;


--
-- Name: facturas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.facturas (
    id integer NOT NULL,
    numero_factura character varying(30),
    vivienda_id integer NOT NULL,
    tarifa_id integer,
    usuario_creador_id integer,
    ano integer NOT NULL,
    mes integer NOT NULL,
    lectura_anterior double precision,
    lectura_actual double precision,
    consumo double precision,
    kwh_subsidiados double precision,
    kwh_excedente double precision,
    costo_subsidiado double precision,
    costo_excedente double precision,
    subtotal_energia double precision,
    cargo_alumbrado double precision,
    cargo_seguridad double precision,
    cargo_toma_lectura double precision,
    cargo_administracion double precision,
    subtotal double precision,
    saldo_anterior double precision,
    total double precision,
    total_pagado double precision,
    estado public.estadofacturaenum,
    observaciones text,
    es_manual boolean,
    fecha_emision timestamp with time zone DEFAULT now(),
    fecha_vencimiento timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone
);


--
-- Name: facturas_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.facturas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: facturas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.facturas_id_seq OWNED BY public.facturas.id;


--
-- Name: lecturas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lecturas (
    id integer NOT NULL,
    vivienda_id integer NOT NULL,
    usuario_id integer NOT NULL,
    ano integer NOT NULL,
    mes integer NOT NULL,
    lectura_anterior double precision,
    lectura_actual double precision,
    consumo double precision,
    sincronizado boolean,
    offline_id character varying(50),
    created_at timestamp with time zone DEFAULT now(),
    estado character varying(30) DEFAULT 'borrador'::character varying
);


--
-- Name: lecturas_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.lecturas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: lecturas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.lecturas_id_seq OWNED BY public.lecturas.id;


--
-- Name: manzanas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.manzanas (
    id integer NOT NULL,
    codigo character varying(20) NOT NULL,
    nombre character varying(100),
    descripcion text,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: manzanas_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.manzanas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: manzanas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.manzanas_id_seq OWNED BY public.manzanas.id;


--
-- Name: pagos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pagos (
    id integer NOT NULL,
    factura_id integer,
    vivienda_id integer,
    usuario_registra_id integer,
    monto double precision NOT NULL,
    concepto character varying(255),
    metodo_pago character varying(50),
    fecha_pago timestamp with time zone NOT NULL,
    referencia character varying(100),
    created_at timestamp with time zone DEFAULT now(),
    tipo_pago character varying(30) DEFAULT 'abono'::character varying,
    periodo_ano integer,
    periodo_mes integer
);


--
-- Name: pagos_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pagos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pagos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pagos_id_seq OWNED BY public.pagos.id;


--
-- Name: tarifas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tarifas (
    id integer NOT NULL,
    ano integer NOT NULL,
    mes integer NOT NULL,
    costo_kwh_subsidiado double precision NOT NULL,
    costo_kwh_pleno double precision NOT NULL,
    consumo_tope_subsidiado integer,
    cargo_alumbrado double precision,
    cargo_seguridad double precision,
    cargo_toma_lectura double precision,
    cargo_administracion double precision,
    fecha_limite_pago integer,
    intereses_mora double precision,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone
);


--
-- Name: tarifas_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tarifas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tarifas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tarifas_id_seq OWNED BY public.tarifas.id;


--
-- Name: usuarios; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usuarios (
    id integer NOT NULL,
    email character varying(255) NOT NULL,
    username character varying(100) NOT NULL,
    hashed_password character varying(255) NOT NULL,
    nombre_completo character varying(255) NOT NULL,
    telefono character varying(20),
    whatsapp character varying(20),
    rol public.roleenum,
    foto_perfil character varying(500),
    is_active boolean,
    is_superuser boolean,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone
);


--
-- Name: usuarios_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.usuarios_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: usuarios_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.usuarios_id_seq OWNED BY public.usuarios.id;


--
-- Name: viviendas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.viviendas (
    id integer NOT NULL,
    numero_casa character varying(20) NOT NULL,
    manzana_id integer NOT NULL,
    propietario character varying(255) NOT NULL,
    cedula character varying(20),
    telefono character varying(20),
    whatsapp character varying(20),
    email character varying(255),
    direccion character varying(500),
    tiene_alumbrado boolean,
    tiene_seguridad boolean,
    tiene_toma_lectura boolean,
    tiene_administracion boolean,
    saldo_a_favor double precision,
    estado character varying(20),
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone
);


--
-- Name: viviendas_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.viviendas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: viviendas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.viviendas_id_seq OWNED BY public.viviendas.id;


--
-- Name: configuraciones id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.configuraciones ALTER COLUMN id SET DEFAULT nextval('public.configuraciones_id_seq'::regclass);


--
-- Name: facturacion_mensual id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturacion_mensual ALTER COLUMN id SET DEFAULT nextval('public.facturacion_mensual_id_seq'::regclass);


--
-- Name: facturas id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturas ALTER COLUMN id SET DEFAULT nextval('public.facturas_id_seq'::regclass);


--
-- Name: lecturas id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lecturas ALTER COLUMN id SET DEFAULT nextval('public.lecturas_id_seq'::regclass);


--
-- Name: manzanas id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.manzanas ALTER COLUMN id SET DEFAULT nextval('public.manzanas_id_seq'::regclass);


--
-- Name: pagos id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pagos ALTER COLUMN id SET DEFAULT nextval('public.pagos_id_seq'::regclass);


--
-- Name: tarifas id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tarifas ALTER COLUMN id SET DEFAULT nextval('public.tarifas_id_seq'::regclass);


--
-- Name: usuarios id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuarios ALTER COLUMN id SET DEFAULT nextval('public.usuarios_id_seq'::regclass);


--
-- Name: viviendas id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.viviendas ALTER COLUMN id SET DEFAULT nextval('public.viviendas_id_seq'::regclass);


--
-- Name: configuraciones configuraciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.configuraciones
    ADD CONSTRAINT configuraciones_pkey PRIMARY KEY (id);


--
-- Name: facturacion_mensual facturacion_mensual_factura_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturacion_mensual
    ADD CONSTRAINT facturacion_mensual_factura_id_key UNIQUE (factura_id);


--
-- Name: facturacion_mensual facturacion_mensual_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturacion_mensual
    ADD CONSTRAINT facturacion_mensual_pkey PRIMARY KEY (id);


--
-- Name: facturas facturas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturas
    ADD CONSTRAINT facturas_pkey PRIMARY KEY (id);


--
-- Name: lecturas lecturas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lecturas
    ADD CONSTRAINT lecturas_pkey PRIMARY KEY (id);


--
-- Name: manzanas manzanas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.manzanas
    ADD CONSTRAINT manzanas_pkey PRIMARY KEY (id);


--
-- Name: pagos pagos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pagos
    ADD CONSTRAINT pagos_pkey PRIMARY KEY (id);


--
-- Name: tarifas tarifas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tarifas
    ADD CONSTRAINT tarifas_pkey PRIMARY KEY (id);


--
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id);


--
-- Name: viviendas viviendas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.viviendas
    ADD CONSTRAINT viviendas_pkey PRIMARY KEY (id);


--
-- Name: idx_factura_vivienda_periodo; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_factura_vivienda_periodo ON public.facturas USING btree (vivienda_id, ano, mes);


--
-- Name: idx_facturacion_mensual_cobro; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_facturacion_mensual_cobro ON public.facturacion_mensual USING btree (ano_cobro, mes_cobro);


--
-- Name: idx_facturacion_mensual_vivienda_cobro; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_facturacion_mensual_vivienda_cobro ON public.facturacion_mensual USING btree (vivienda_id, ano_cobro, mes_cobro);


--
-- Name: idx_lectura_vivienda_periodo; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_lectura_vivienda_periodo ON public.lecturas USING btree (vivienda_id, ano, mes);


--
-- Name: idx_pago_factura_fecha; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pago_factura_fecha ON public.pagos USING btree (factura_id, fecha_pago);


--
-- Name: idx_pago_periodo; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pago_periodo ON public.pagos USING btree (periodo_ano, periodo_mes);


--
-- Name: idx_pago_vivienda_periodo; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_pago_vivienda_periodo ON public.pagos USING btree (vivienda_id, periodo_ano, periodo_mes);


--
-- Name: idx_tarifa_ano_mes; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_tarifa_ano_mes ON public.tarifas USING btree (ano, mes);


--
-- Name: idx_vivienda_manzana_casa; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_vivienda_manzana_casa ON public.viviendas USING btree (manzana_id, numero_casa);


--
-- Name: ix_configuraciones_clave; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_configuraciones_clave ON public.configuraciones USING btree (clave);


--
-- Name: ix_configuraciones_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_configuraciones_id ON public.configuraciones USING btree (id);


--
-- Name: ix_facturacion_mensual_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_facturacion_mensual_id ON public.facturacion_mensual USING btree (id);


--
-- Name: ix_facturas_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_facturas_id ON public.facturas USING btree (id);


--
-- Name: ix_facturas_numero_factura; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_facturas_numero_factura ON public.facturas USING btree (numero_factura);


--
-- Name: ix_lecturas_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_lecturas_id ON public.lecturas USING btree (id);


--
-- Name: ix_manzanas_codigo; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_manzanas_codigo ON public.manzanas USING btree (codigo);


--
-- Name: ix_manzanas_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_manzanas_id ON public.manzanas USING btree (id);


--
-- Name: ix_pagos_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_pagos_id ON public.pagos USING btree (id);


--
-- Name: ix_tarifas_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_tarifas_id ON public.tarifas USING btree (id);


--
-- Name: ix_usuarios_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_usuarios_email ON public.usuarios USING btree (email);


--
-- Name: ix_usuarios_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_usuarios_id ON public.usuarios USING btree (id);


--
-- Name: ix_usuarios_username; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ix_usuarios_username ON public.usuarios USING btree (username);


--
-- Name: ix_viviendas_cedula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_viviendas_cedula ON public.viviendas USING btree (cedula);


--
-- Name: ix_viviendas_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_viviendas_id ON public.viviendas USING btree (id);


--
-- Name: facturacion_mensual facturacion_mensual_factura_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturacion_mensual
    ADD CONSTRAINT facturacion_mensual_factura_id_fkey FOREIGN KEY (factura_id) REFERENCES public.facturas(id);


--
-- Name: facturacion_mensual facturacion_mensual_vivienda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturacion_mensual
    ADD CONSTRAINT facturacion_mensual_vivienda_id_fkey FOREIGN KEY (vivienda_id) REFERENCES public.viviendas(id);


--
-- Name: facturas facturas_tarifa_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturas
    ADD CONSTRAINT facturas_tarifa_id_fkey FOREIGN KEY (tarifa_id) REFERENCES public.tarifas(id);


--
-- Name: facturas facturas_usuario_creador_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturas
    ADD CONSTRAINT facturas_usuario_creador_id_fkey FOREIGN KEY (usuario_creador_id) REFERENCES public.usuarios(id);


--
-- Name: facturas facturas_vivienda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.facturas
    ADD CONSTRAINT facturas_vivienda_id_fkey FOREIGN KEY (vivienda_id) REFERENCES public.viviendas(id);


--
-- Name: lecturas lecturas_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lecturas
    ADD CONSTRAINT lecturas_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: lecturas lecturas_vivienda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lecturas
    ADD CONSTRAINT lecturas_vivienda_id_fkey FOREIGN KEY (vivienda_id) REFERENCES public.viviendas(id);


--
-- Name: pagos pagos_factura_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pagos
    ADD CONSTRAINT pagos_factura_id_fkey FOREIGN KEY (factura_id) REFERENCES public.facturas(id);


--
-- Name: pagos pagos_usuario_registra_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pagos
    ADD CONSTRAINT pagos_usuario_registra_id_fkey FOREIGN KEY (usuario_registra_id) REFERENCES public.usuarios(id);


--
-- Name: pagos pagos_vivienda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pagos
    ADD CONSTRAINT pagos_vivienda_id_fkey FOREIGN KEY (vivienda_id) REFERENCES public.viviendas(id);


--
-- Name: viviendas viviendas_manzana_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.viviendas
    ADD CONSTRAINT viviendas_manzana_id_fkey FOREIGN KEY (manzana_id) REFERENCES public.manzanas(id);


--
-- Name: configuraciones; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.configuraciones ENABLE ROW LEVEL SECURITY;

--
-- Name: facturas; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.facturas ENABLE ROW LEVEL SECURITY;

--
-- Name: lecturas; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.lecturas ENABLE ROW LEVEL SECURITY;

--
-- Name: manzanas; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.manzanas ENABLE ROW LEVEL SECURITY;

--
-- Name: pagos; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.pagos ENABLE ROW LEVEL SECURITY;

--
-- Name: tarifas; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tarifas ENABLE ROW LEVEL SECURITY;

--
-- Name: usuarios; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;

--
-- Name: viviendas; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.viviendas ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

\unrestrict gXr6cNUUclBhPvxa4eetQfDLKg8JYVKmtf57N02rq40b9u00sAPPebT9GgjGrpn


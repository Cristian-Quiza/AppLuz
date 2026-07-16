import { useEffect, useMemo, useRef, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { CalendarDays, Edit3, Home, MessageCircle, Printer, Receipt, Save, Search, Trash2, User, WalletCards } from 'lucide-react';
import { api, apiUrl } from '@/lib/api';
import { useAuthStore } from '@/store/auth';
import { Configuracion, Factura, Pago, Vivienda } from '@/types';
import { formatCurrency, formatDateTime, getCurrentPeriod, getMonthName } from '@/lib/utils';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';

const meses = [
  { value: '1', label: 'Enero' },
  { value: '2', label: 'Febrero' },
  { value: '3', label: 'Marzo' },
  { value: '4', label: 'Abril' },
  { value: '5', label: 'Mayo' },
  { value: '6', label: 'Junio' },
  { value: '7', label: 'Julio' },
  { value: '8', label: 'Agosto' },
  { value: '9', label: 'Septiembre' },
  { value: '10', label: 'Octubre' },
  { value: '11', label: 'Noviembre' },
  { value: '12', label: 'Diciembre' },
];

const anos = Array.from({ length: 7 }, (_, i) => (new Date().getFullYear() - 2 + i).toString());

function getPeriodoConsumo(anoCobro: number, mesCobro: number) {
  if (mesCobro === 1) return { ano: anoCobro - 1, mes: 12 };
  return { ano: anoCobro, mes: mesCobro - 1 };
}

function normalizeManzana(value?: string | number | null) {
  const raw = String(value || '').trim();
  if (!raw) return 'MZ';
  return /^mz\b/i.test(raw) ? raw.replace(/\s+/g, ' ') : `MZ ${raw}`;
}

function getCasaLabel(vivienda?: Vivienda) {
  if (!vivienda) return '-';
  return `${normalizeManzana(vivienda.manzana_codigo || vivienda.manzana_id)} - C ${String(vivienda.numero_casa).padStart(2, '0')}`;
}

function getEstadoLabel(factura: Factura) {
  const total = factura.total || 0;
  const pagado = factura.total_pagado || 0;
  const saldo = total - pagado;
  if (saldo < 0) return 'SOBREPAGO';
  if (saldo <= 1) return 'PAGADO';
  if (pagado > 0) return 'ABONO';
  return 'PENDIENTE';
}

function buildReferencePreview(factura?: Factura | null) {
  if (!factura) return '';
  const now = new Date();
  const stamp = [
    now.getFullYear(),
    String(now.getMonth() + 1).padStart(2, '0'),
    String(now.getDate()).padStart(2, '0'),
    String(now.getHours()).padStart(2, '0'),
    String(now.getMinutes()).padStart(2, '0'),
    String(now.getSeconds()).padStart(2, '0'),
  ].join('');
  return `REC-${factura.numero_factura || `FAC-${factura.id}`}-${stamp}`;
}

export default function ControlCobrosPagosPage() {
  const { token } = useAuthStore();
  const queryClient = useQueryClient();
  const currentPeriod = getCurrentPeriod();
  const periodoInicializadoRef = useRef(false);

  const [selectedAno, setSelectedAno] = useState(currentPeriod.ano.toString());
  const [selectedMes, setSelectedMes] = useState(currentPeriod.mes.toString());
  const [searchTerm, setSearchTerm] = useState('');
  const [selectedFacturaId, setSelectedFacturaId] = useState<number | null>(null);
  const [pagoData, setPagoData] = useState({
    tipo_pago: 'abono',
    monto: '',
    metodo_pago: 'efectivo',
    observaciones: '',
  });
  const [editingPagoId, setEditingPagoId] = useState<number | null>(null);
  const [editingPagoData, setEditingPagoData] = useState({
    tipo_pago: 'abono',
    monto: '',
    metodo_pago: 'efectivo',
    concepto: '',
  });
  const [message, setMessage] = useState('');

  const ano = Number(selectedAno);
  const mes = Number(selectedMes);
  const periodoConsumo = getPeriodoConsumo(ano, mes);

  const { data: configuracionesActuales } = useQuery<Configuracion[]>({
    queryKey: ['configuraciones-actuales', 'control-cobros-pagos'],
    queryFn: () => api.get<Configuracion[]>('/configuraciones/actuales', token || undefined),
    enabled: !!token,
  });

  useEffect(() => {
    if (periodoInicializadoRef.current || !configuracionesActuales?.length) return;
    const anioConfig = configuracionesActuales.find((config) => config.clave === 'periodo_anio')?.valor;
    const mesConfig = configuracionesActuales.find((config) => config.clave === 'periodo_mes')?.valor;
    const anio = Number(anioConfig);
    const mesConfigNumber = Number(mesConfig);
    if (!Number.isNaN(anio) && anio > 0 && !Number.isNaN(mesConfigNumber) && mesConfigNumber >= 1 && mesConfigNumber <= 12) {
      setSelectedAno(String(anio));
      setSelectedMes(String(mesConfigNumber));
    }
    periodoInicializadoRef.current = true;
  }, [configuracionesActuales]);

  const { data: facturas, isLoading: loadingFacturas } = useQuery<Factura[]>({
    queryKey: ['control-cobros-pagos-facturas', ano, mes],
    queryFn: () => api.get<Factura[]>(`/facturas?ano_cobro=${ano}&mes_cobro=${mes}`, token || undefined),
    enabled: !!token,
  });

  const { data: viviendas } = useQuery<Vivienda[]>({
    queryKey: ['viviendas'],
    queryFn: () => api.get<Vivienda[]>('/viviendas', token || undefined),
    enabled: !!token,
  });

  const viviendasById = useMemo(() => new Map((viviendas || []).map((vivienda) => [vivienda.id, vivienda])), [viviendas]);
  const selectedFactura = useMemo(() => (facturas || []).find((factura) => factura.id === selectedFacturaId) || null, [facturas, selectedFacturaId]);
  const selectedVivienda = selectedFactura ? viviendasById.get(selectedFactura.vivienda_id) : undefined;

  const { data: pagos } = useQuery<Pago[]>({
    queryKey: ['control-cobros-pagos-pagos', periodoConsumo.ano, periodoConsumo.mes, selectedFactura?.id, selectedVivienda?.id],
    queryFn: () => {
      const params = new URLSearchParams({ ano: String(periodoConsumo.ano), mes: String(periodoConsumo.mes) });
      if (selectedVivienda?.id) {
        params.set('vivienda_id', String(selectedVivienda.id));
      } else if (selectedFactura?.id) {
        params.set('factura_id', String(selectedFactura.id));
      }
      return api.get<Pago[]>(`/pagos?${params.toString()}`, token || undefined);
    },
    enabled: !!token && !!selectedFactura,
  });

  const registrarPagoMutation = useMutation({
    mutationFn: ({ facturaId, data }: { facturaId: number; data: Record<string, unknown> }) =>
      api.post(`/facturas/${facturaId}/pago`, data, token || undefined),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['control-cobros-pagos-facturas'] });
      queryClient.invalidateQueries({ queryKey: ['control-cobros-pagos-pagos'] });
      queryClient.invalidateQueries({ queryKey: ['facturas'] });
      queryClient.invalidateQueries({ queryKey: ['pagos'] });
      setPagoData({ tipo_pago: 'abono', monto: '', metodo_pago: 'efectivo', observaciones: '' });
      setMessage('Pago registrado y tabla actualizada.');
    },
    onError: (error) => {
      setMessage(error instanceof Error ? error.message : 'No se pudo registrar el pago.');
    },
  });

  const updatePagoMutation = useMutation<Pago, Error, { pagoId: number; data: Record<string, unknown> }>({
    mutationFn: ({ pagoId, data }: { pagoId: number; data: Record<string, unknown> }) =>
      api.put<Pago>(`/pagos/${pagoId}`, data, token || undefined),
    onSuccess: async (updatedPago, variables) => {
      queryClient.setQueriesData<Pago[]>({ queryKey: ['control-cobros-pagos-pagos'] }, (current) => {
        if (!current) return current;
        return current.map((pago) =>
          pago.id === variables.pagoId
            ? { ...pago, ...updatedPago, propietario: pago.propietario, cedula: pago.cedula, manzana_codigo: pago.manzana_codigo, numero_casa: pago.numero_casa, numero_factura: pago.numero_factura, total_factura: pago.total_factura }
            : pago
        );
      });
      await Promise.all([
        queryClient.invalidateQueries({ queryKey: ['control-cobros-pagos-facturas'], refetchType: 'active' }),
        queryClient.invalidateQueries({ queryKey: ['control-cobros-pagos-pagos'], refetchType: 'active' }),
        queryClient.invalidateQueries({ queryKey: ['facturas'], refetchType: 'active' }),
        queryClient.invalidateQueries({ queryKey: ['pagos'], refetchType: 'active' }),
      ]);
      setEditingPagoId(null);
      setMessage('Pago actualizado y cartera recalculada.');
    },
    onError: (error) => {
      setMessage(error instanceof Error ? error.message : 'No se pudo actualizar el pago.');
    },
  });

  const deletePagoMutation = useMutation({
    mutationFn: (pagoId: number) => api.delete(`/pagos/${pagoId}`, token || undefined),
    onSuccess: async (_, pagoId) => {
      queryClient.setQueriesData<Pago[]>({ queryKey: ['control-cobros-pagos-pagos'] }, (current) => {
        if (!current) return current;
        return current.filter((pago) => pago.id !== pagoId);
      });
      await Promise.all([
        queryClient.invalidateQueries({ queryKey: ['control-cobros-pagos-facturas'], refetchType: 'active' }),
        queryClient.invalidateQueries({ queryKey: ['control-cobros-pagos-pagos'], refetchType: 'active' }),
        queryClient.invalidateQueries({ queryKey: ['facturas'], refetchType: 'active' }),
        queryClient.invalidateQueries({ queryKey: ['pagos'], refetchType: 'active' }),
      ]);
      setEditingPagoId(null);
      setMessage('Pago eliminado y cartera recalculada.');
    },
    onError: (error) => {
      setMessage(error instanceof Error ? error.message : 'No se pudo eliminar el pago.');
    },
  });

  const filteredFacturas = useMemo(() => {
    const q = searchTerm.trim().toLowerCase();
    const rows = facturas || [];
    if (!q) return rows;
    return rows.filter((factura) => {
      const vivienda = viviendasById.get(factura.vivienda_id);
      const casa = getCasaLabel(vivienda).toLowerCase();
      return (
        factura.numero_factura?.toLowerCase().includes(q) ||
        vivienda?.propietario?.toLowerCase().includes(q) ||
        vivienda?.cedula?.toLowerCase().includes(q) ||
        vivienda?.numero_casa?.toLowerCase().includes(q) ||
        casa.includes(q) ||
        String(vivienda?.manzana_id || '').includes(q)
      );
    });
  }, [facturas, searchTerm, viviendasById]);

  const selectedPagos = useMemo(() => {
    if (!selectedFactura) return [];
    return (pagos || []).filter((pago) => {
      if (pago.factura_id === selectedFactura.id) return true;
      return !pago.factura_id && !!selectedVivienda?.id && pago.vivienda_id === selectedVivienda.id;
    });
  }, [pagos, selectedFactura, selectedVivienda]);

  const saldoActual = selectedFactura ? Math.max((selectedFactura.total || 0) - (selectedFactura.total_pagado || 0), 0) : 0;
  const monto = Number(pagoData.monto || 0);
  const saldoDespues = saldoActual - monto;

  useEffect(() => {
    setMessage('');
    setEditingPagoId(null);
    setPagoData({ tipo_pago: 'abono', monto: '', metodo_pago: 'efectivo', observaciones: '' });
  }, [selectedFacturaId]);

  useEffect(() => {
    if (pagoData.tipo_pago !== 'pago_total') return;
    setPagoData((prev) => ({ ...prev, monto: String(Math.round(saldoActual)) }));
  }, [pagoData.tipo_pago, saldoActual]);

  useEffect(() => {
    if (!selectedFacturaId) return;
    if (!filteredFacturas.some((factura) => factura.id === selectedFacturaId)) {
      setSelectedFacturaId(null);
    }
  }, [filteredFacturas, selectedFacturaId]);

  const resumen = useMemo(() => {
    return (facturas || []).reduce(
      (acc, factura) => {
        const total = factura.total || 0;
        const pagado = factura.total_pagado || 0;
        acc.facturado += total;
        acc.pagado += pagado;
        acc.pendiente += total - pagado;
        return acc;
      },
      { facturado: 0, pagado: 0, pendiente: 0 }
    );
  }, [facturas]);

  const handleRegistrarPago = () => {
    setMessage('');
    if (!selectedFactura) {
      setMessage('Selecciona una factura para registrar el pago.');
      return;
    }
    if (!monto || Number.isNaN(monto) || monto <= 0) {
      setMessage('Ingresa un valor de pago valido.');
      return;
    }

    registrarPagoMutation.mutate({
      facturaId: selectedFactura.id,
      data: {
        monto,
        tipo_pago: pagoData.tipo_pago,
        metodo_pago: pagoData.metodo_pago,
        referencia: buildReferencePreview(selectedFactura),
        fecha_pago: new Date().toISOString(),
        concepto:
          pagoData.observaciones ||
          `${pagoData.tipo_pago === 'pago_total' ? 'Pago total' : 'Abono'} ${getMonthName(mes)} ${ano} - ${selectedVivienda?.propietario || selectedFactura.numero_factura}`,
      },
    });
  };

  const fetchPagoPdf = async (pagoId: number) => {
    const response = await fetch(apiUrl(`/pagos/${pagoId}/pdf`), {
      headers: token ? { Authorization: `Bearer ${token}` } : undefined,
    });
    if (!response.ok) throw new Error('No se pudo generar el recibo PDF.');
    return response.blob();
  };

  const handlePrintPago = async (pago: Pago) => {
    try {
      const blob = await fetchPagoPdf(pago.id);
      const url = URL.createObjectURL(blob);
      const printWindow = window.open(url, '_blank', 'noopener,noreferrer');
      if (!printWindow) {
        setMessage('El navegador bloqueo la ventana de impresion. Permite ventanas emergentes para imprimir.');
        URL.revokeObjectURL(url);
        return;
      }
      printWindow.addEventListener('load', () => printWindow.print(), { once: true });
      setTimeout(() => URL.revokeObjectURL(url), 60000);
    } catch (error) {
      setMessage(error instanceof Error ? error.message : 'No se pudo imprimir el recibo.');
    }
  };

  const handleSharePago = async (pago: Pago) => {
    try {
      const blob = await fetchPagoPdf(pago.id);
      const filename = `recibo-pago-${pago.referencia || pago.id}.pdf`;
      const file = new File([blob], filename, { type: 'application/pdf' });
      const vivienda = pago.vivienda_id ? viviendasById.get(pago.vivienda_id) : undefined;
      const telefono = (vivienda?.whatsapp || vivienda?.telefono || '').replace(/\D/g, '');
      const messageText = `Hola ${pago.propietario || vivienda?.propietario || ''}, te compartimos el recibo del ${pago.tipo_pago === 'pago_total' ? 'pago total' : 'abono'} por ${formatCurrency(pago.monto)}. Referencia: ${pago.referencia || pago.id}.`;

      if (navigator.canShare?.({ files: [file] })) {
        await navigator.share({ files: [file], title: 'Recibo de pago', text: messageText });
        return;
      }

      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = filename;
      link.click();
      setTimeout(() => URL.revokeObjectURL(url), 30000);
      const whatsappPhone = telefono ? `57${telefono.replace(/^57/, '')}` : '';
      window.open(`https://wa.me/${whatsappPhone}?text=${encodeURIComponent(`${messageText} Ya descargue el PDF para adjuntarlo.`)}`, '_blank', 'noopener,noreferrer');
    } catch (error) {
      setMessage(error instanceof Error ? error.message : 'No se pudo preparar el envio por WhatsApp.');
    }
  };

  const startEditPago = (pago: Pago) => {
    setEditingPagoId(pago.id);
    setEditingPagoData({
      tipo_pago: pago.tipo_pago || 'abono',
      monto: String(Math.round(pago.monto || 0)),
      metodo_pago: pago.metodo_pago || 'efectivo',
      concepto: pago.concepto || '',
    });
    setMessage('');
  };

  const handleUpdatePago = (pago: Pago) => {
    const montoEditado = Number(editingPagoData.monto || 0);
    if (!montoEditado || Number.isNaN(montoEditado) || montoEditado <= 0) {
      setMessage('Ingresa un valor valido para actualizar el pago.');
      return;
    }
    updatePagoMutation.mutate({
      pagoId: pago.id,
      data: {
        monto: montoEditado,
        tipo_pago: editingPagoData.tipo_pago,
        metodo_pago: editingPagoData.metodo_pago,
        concepto: editingPagoData.concepto,
      },
    });
  };

  const handleDeletePago = (pago: Pago) => {
    const ok = window.confirm(`Eliminar el pago ${pago.referencia || pago.id} por ${formatCurrency(pago.monto)}?`);
    if (!ok) return;
    deletePagoMutation.mutate(pago.id);
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-3xl font-bold">Control de Cobros y Pagos</h1>
        <p className="text-muted-foreground">Consulta por periodo, busca por cedula, nombre, casa, factura o referencia y registra pagos.</p>
      </div>

      <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
        <Card><CardContent className="pt-4"><p className="text-sm text-muted-foreground">Facturado</p><p className="text-2xl font-bold">{formatCurrency(resumen.facturado)}</p></CardContent></Card>
        <Card><CardContent className="pt-4"><p className="text-sm text-muted-foreground">Recaudado</p><p className="text-2xl font-bold text-emerald-500">{formatCurrency(resumen.pagado)}</p></CardContent></Card>
        <Card><CardContent className="pt-4"><p className="text-sm text-muted-foreground">Pendiente</p><p className="text-2xl font-bold text-amber-500">{formatCurrency(resumen.pendiente)}</p></CardContent></Card>
      </div>

      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2"><Search className="h-5 w-5" /> Filtros</CardTitle></CardHeader>
        <CardContent>
          <div className="grid grid-cols-1 gap-4 md:grid-cols-4">
            <div>
              <Label>Mes de cobro</Label>
              <Select value={selectedMes} onValueChange={setSelectedMes}>
                <SelectTrigger className="mt-1"><SelectValue /></SelectTrigger>
                <SelectContent>{meses.map((item) => <SelectItem key={item.value} value={item.value}>{item.label}</SelectItem>)}</SelectContent>
              </Select>
            </div>
            <div>
              <Label>Ano de cobro</Label>
              <Select value={selectedAno} onValueChange={setSelectedAno}>
                <SelectTrigger className="mt-1"><SelectValue /></SelectTrigger>
                <SelectContent>{anos.map((item) => <SelectItem key={item} value={item}>{item}</SelectItem>)}</SelectContent>
              </Select>
            </div>
            <div className="md:col-span-2">
              <Label>Buscar por manzana, cedula, nombre, casa, factura o referencia</Label>
              <div className="relative mt-1">
                <Search className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
                <Input className="pl-10" value={searchTerm} onChange={(event) => setSearchTerm(event.target.value)} placeholder="Ej: MZ 184, 40361567, Claudia, FAC..." />
              </div>
            </div>
          </div>
        </CardContent>
      </Card>

      <div className="grid grid-cols-1 gap-6 xl:grid-cols-[minmax(0,1.15fr)_minmax(320px,0.85fr)]">
        <Card>
          <CardHeader><CardTitle className="flex items-center gap-2"><WalletCards className="h-5 w-5" /> Registrar pago</CardTitle></CardHeader>
          <CardContent className="space-y-4">
            {selectedFactura ? (
              <>
                <div className="grid gap-3 text-sm md:grid-cols-3">
                  <p className="flex items-center gap-2"><Home className="h-4 w-4 text-muted-foreground" /><span className="font-medium">{getCasaLabel(selectedVivienda)}</span></p>
                  <p className="flex items-center gap-2"><User className="h-4 w-4 text-muted-foreground" />{selectedVivienda?.propietario || '-'} · {selectedVivienda?.cedula || '-'}</p>
                  <p className="flex items-center gap-2"><CalendarDays className="h-4 w-4 text-muted-foreground" />{getMonthName(mes)} {ano}</p>
                </div>

                <div className="grid grid-cols-2 gap-3 text-sm md:grid-cols-4">
                  <div className="rounded-md border p-3"><p className="text-muted-foreground">Saldo actual</p><p className="font-bold">{formatCurrency(saldoActual)}</p></div>
                  <div className="rounded-md border p-3"><p className="text-muted-foreground">Saldo despues</p><p className={saldoDespues <= 0 ? 'font-bold text-emerald-600' : 'font-bold text-amber-600'}>{formatCurrency(saldoDespues)}</p></div>
                  <div className="rounded-md border p-3 md:col-span-2"><p className="text-muted-foreground">Referencia automatica</p><p className="truncate font-mono text-xs">{buildReferencePreview(selectedFactura)}</p></div>
                </div>

                <div className="grid gap-3 md:grid-cols-4">
                  <div>
                    <Label>Tipo</Label>
                    <Select value={pagoData.tipo_pago} onValueChange={(value) => setPagoData((prev) => ({ ...prev, tipo_pago: value }))}>
                      <SelectTrigger className="mt-1"><SelectValue /></SelectTrigger>
                      <SelectContent>
                        <SelectItem value="abono">Abono</SelectItem>
                        <SelectItem value="pago_total">Pago total</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>
                  <div>
                    <Label>Valor recibido</Label>
                    <Input className="mt-1" type="number" min={0} step="100" value={pagoData.monto} onChange={(event) => setPagoData((prev) => ({ ...prev, monto: event.target.value }))} placeholder="0" />
                  </div>
                  <div>
                    <Label>Metodo</Label>
                    <Select value={pagoData.metodo_pago} onValueChange={(value) => setPagoData((prev) => ({ ...prev, metodo_pago: value }))}>
                      <SelectTrigger className="mt-1"><SelectValue /></SelectTrigger>
                      <SelectContent>
                        <SelectItem value="efectivo">Efectivo</SelectItem>
                        <SelectItem value="nequi">Nequi</SelectItem>
                        <SelectItem value="daviplata">Daviplata</SelectItem>
                        <SelectItem value="transferencia">Transferencia</SelectItem>
                        <SelectItem value="otro">Otro</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>
                  <div>
                    <Label>Observacion</Label>
                    <Input className="mt-1" value={pagoData.observaciones} onChange={(event) => setPagoData((prev) => ({ ...prev, observaciones: event.target.value }))} placeholder="Opcional" />
                  </div>
                </div>

                <div className="flex flex-col gap-3 md:flex-row md:items-center md:justify-between">
                  <p className="text-sm text-muted-foreground">{message || 'El monto queda editable aunque selecciones pago total.'}</p>
                  <Button onClick={handleRegistrarPago} disabled={registrarPagoMutation.isPending}>
                    <Save className="mr-2 h-4 w-4" />
                    Guardar pago
                  </Button>
                </div>
              </>
            ) : (
              <p className="text-sm text-muted-foreground">Selecciona un recibo de la tabla inferior para registrar un abono o pago total.</p>
            )}
          </CardContent>
        </Card>

        <Card>
          <CardHeader><CardTitle>Ultimos pagos del periodo</CardTitle></CardHeader>
          <CardContent className="max-h-[295px] space-y-3 overflow-y-auto">
            {selectedFactura && selectedPagos.slice(0, 8).map((pago) => (
              <div key={pago.id} className="rounded-md border p-3 text-sm">
                {editingPagoId === pago.id ? (
                  <div className="mb-3 space-y-3 rounded-md border bg-background/60 p-3">
                    <div className="grid grid-cols-2 gap-2">
                      <div>
                        <Label className="text-xs">Tipo</Label>
                        <Select value={editingPagoData.tipo_pago} onValueChange={(value) => setEditingPagoData((prev) => ({ ...prev, tipo_pago: value }))}>
                          <SelectTrigger className="mt-1 h-9"><SelectValue /></SelectTrigger>
                          <SelectContent>
                            <SelectItem value="abono">Abono</SelectItem>
                            <SelectItem value="pago_total">Pago total</SelectItem>
                          </SelectContent>
                        </Select>
                      </div>
                      <div>
                        <Label className="text-xs">Valor</Label>
                        <Input className="mt-1 h-9" type="number" min={0} step="100" value={editingPagoData.monto} onChange={(event) => setEditingPagoData((prev) => ({ ...prev, monto: event.target.value }))} />
                      </div>
                      <div>
                        <Label className="text-xs">Metodo</Label>
                        <Select value={editingPagoData.metodo_pago} onValueChange={(value) => setEditingPagoData((prev) => ({ ...prev, metodo_pago: value }))}>
                          <SelectTrigger className="mt-1 h-9"><SelectValue /></SelectTrigger>
                          <SelectContent>
                            <SelectItem value="efectivo">Efectivo</SelectItem>
                            <SelectItem value="nequi">Nequi</SelectItem>
                            <SelectItem value="daviplata">Daviplata</SelectItem>
                            <SelectItem value="transferencia">Transferencia</SelectItem>
                            <SelectItem value="otro">Otro</SelectItem>
                          </SelectContent>
                        </Select>
                      </div>
                      <div>
                        <Label className="text-xs">Observacion</Label>
                        <Input className="mt-1 h-9" value={editingPagoData.concepto} onChange={(event) => setEditingPagoData((prev) => ({ ...prev, concepto: event.target.value }))} />
                      </div>
                    </div>
                    <div className="flex justify-end gap-2">
                      <Button size="sm" variant="outline" onClick={() => setEditingPagoId(null)}>Cancelar</Button>
                      <Button size="sm" onClick={() => handleUpdatePago(pago)} disabled={updatePagoMutation.isPending}>
                        {updatePagoMutation.isPending ? 'Guardando...' : 'Guardar cambios'}
                      </Button>
                    </div>
                  </div>
                ) : (
                  <div className="mb-3 flex flex-wrap justify-end gap-2">
                    <Button size="sm" variant="outline" onClick={() => handlePrintPago(pago)} disabled={updatePagoMutation.isPending || deletePagoMutation.isPending} title="Imprimir recibo PDF">
                      <Printer className="h-4 w-4" />
                    </Button>
                    <Button size="sm" variant="outline" onClick={() => handleSharePago(pago)} disabled={updatePagoMutation.isPending || deletePagoMutation.isPending} title="Compartir por WhatsApp">
                      <MessageCircle className="h-4 w-4" />
                    </Button>
                    <Button size="sm" variant="outline" onClick={() => startEditPago(pago)} disabled={updatePagoMutation.isPending || deletePagoMutation.isPending} title="Editar pago">
                      <Edit3 className="h-4 w-4" />
                    </Button>
                    <Button size="sm" variant="destructive" onClick={() => handleDeletePago(pago)} disabled={deletePagoMutation.isPending} title="Eliminar pago">
                      <Trash2 className="h-4 w-4" />
                    </Button>
                  </div>
                )}
                <div className="flex items-center justify-between gap-3">
                  <span className="font-medium">{pago.propietario || pago.cedula || 'Pago'}</span>
                  <span className="font-bold text-emerald-600">{formatCurrency(pago.monto)}</span>
                </div>
                <div className="text-xs text-muted-foreground">{pago.referencia || pago.numero_factura || 'Sin referencia'} · {pago.metodo_pago || 'Sin metodo'} · {formatDateTime(pago.fecha_pago)}</div>
              </div>
            ))}
            {selectedFactura && selectedPagos.length === 0 && <p className="text-sm text-muted-foreground">No hay pagos registrados para este recibo.</p>}
          </CardContent>
        </Card>
      </div>

      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2"><Receipt className="h-5 w-5" /> Recibos del periodo</CardTitle></CardHeader>
        <CardContent className="overflow-x-auto">
          {loadingFacturas ? (
            <p>Cargando facturas...</p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Casa</TableHead>
                  <TableHead>Propietario</TableHead>
                  <TableHead>Cedula</TableHead>
                  <TableHead>Factura</TableHead>
                  <TableHead className="text-right">Total</TableHead>
                  <TableHead className="text-right">Pagado</TableHead>
                  <TableHead className="text-right">Saldo</TableHead>
                  <TableHead>Estado</TableHead>
                  <TableHead className="text-right">Accion</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {filteredFacturas.map((factura) => {
                  const vivienda = viviendasById.get(factura.vivienda_id);
                  const saldo = (factura.total || 0) - (factura.total_pagado || 0);
                  const selected = factura.id === selectedFacturaId;
                  return (
                    <TableRow key={factura.id} className={selected ? 'bg-emerald-500/10' : undefined}>
                      <TableCell className="font-medium">{getCasaLabel(vivienda)}</TableCell>
                      <TableCell>{vivienda?.propietario || '-'}</TableCell>
                      <TableCell>{vivienda?.cedula || '-'}</TableCell>
                      <TableCell>{factura.numero_factura || `FAC-${factura.id}`}</TableCell>
                      <TableCell className="text-right">{formatCurrency(factura.total || 0)}</TableCell>
                      <TableCell className="text-right text-emerald-600">{formatCurrency(factura.total_pagado || 0)}</TableCell>
                      <TableCell className="text-right">{formatCurrency(saldo)}</TableCell>
                      <TableCell>{getEstadoLabel(factura)}</TableCell>
                      <TableCell className="text-right">
                        <Button size="sm" variant={selected ? 'default' : 'outline'} onClick={() => setSelectedFacturaId(selected ? null : factura.id)}>
                          {selected ? 'Deseleccionar' : 'Seleccionar'}
                        </Button>
                      </TableCell>
                    </TableRow>
                  );
                })}
                {filteredFacturas.length === 0 && (
                  <TableRow>
                    <TableCell colSpan={9} className="py-8 text-center text-muted-foreground">No hay facturas para los filtros seleccionados.</TableCell>
                  </TableRow>
                )}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>
    </div>
  );
}

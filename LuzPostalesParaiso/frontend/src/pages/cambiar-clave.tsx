import { type FormEvent, useState } from 'react';
import { KeyRound, LogOut } from 'lucide-react';
import { toast } from 'sonner';
import { api } from '@/lib/api';
import { useAuthStore } from '@/store/auth';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';

/** Primer ingreso de un propietario: su clave es la cédula y debe crear una propia. */
export default function CambiarClavePage() {
  const { token, usuario, logout, marcarClaveCambiada } = useAuthStore();
  const [claveNueva, setClaveNueva] = useState('');
  const [confirmacion, setConfirmacion] = useState('');
  const [error, setError] = useState('');
  const [guardando, setGuardando] = useState(false);

  const onSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setError('');
    if (claveNueva.length < 8) return setError('La contraseña debe tener al menos 8 caracteres.');
    if (claveNueva !== confirmacion) return setError('Las contraseñas no coinciden.');
    setGuardando(true);
    try {
      // La clave actual de un propietario en primer ingreso es su cédula (= usuario).
      await api.post('/auth/cambiar-clave', { clave_actual: usuario?.username, clave_nueva: claveNueva }, token || undefined);
      toast.success('Contraseña creada');
      marcarClaveCambiada();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'No se pudo guardar la contraseña.');
    } finally {
      setGuardando(false);
    }
  };

  return (
    <div className="min-h-screen bg-[#0b1220] text-white">
      <div className="absolute inset-0 bg-[radial-gradient(circle_at_top_left,rgba(16,185,129,0.18),transparent_30%),radial-gradient(circle_at_top_right,rgba(59,130,246,0.16),transparent_28%)]" />
      <main className="relative mx-auto flex min-h-screen max-w-md items-center px-4 py-10">
        <Card className="w-full border-white/10 bg-white/[0.08] text-white backdrop-blur">
          <CardHeader>
            <KeyRound className="mb-2 h-7 w-7 text-emerald-300" />
            <CardTitle className="text-2xl text-white">Crea tu contraseña</CardTitle>
            <p className="text-sm text-white/65">
              Hola{usuario?.nombre_completo ? `, ${usuario.nombre_completo}` : ''}. Es tu primer ingreso: tu contraseña
              actual es tu cédula. Crea una propia para proteger tus recibos y pagos.
            </p>
          </CardHeader>
          <CardContent>
            <form onSubmit={onSubmit} className="space-y-4">
              <div className="space-y-1.5">
                <Label htmlFor="clave-nueva" className="text-white/80">Nueva contraseña</Label>
                <Input
                  id="clave-nueva"
                  type="password"
                  autoComplete="new-password"
                  value={claveNueva}
                  onChange={(e) => setClaveNueva(e.target.value)}
                  className="border-white/15 bg-slate-950/70 text-white"
                />
                <p className="text-xs text-white/50">Mínimo 8 caracteres y distinta de tu cédula.</p>
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="clave-confirmacion" className="text-white/80">Repite la contraseña</Label>
                <Input
                  id="clave-confirmacion"
                  type="password"
                  autoComplete="new-password"
                  value={confirmacion}
                  onChange={(e) => setConfirmacion(e.target.value)}
                  className="border-white/15 bg-slate-950/70 text-white"
                />
              </div>
              {error && <p role="alert" className="text-sm text-red-400">{error}</p>}
              <Button type="submit" disabled={guardando} className="w-full bg-emerald-600 hover:bg-emerald-700">
                {guardando ? 'Guardando…' : 'Guardar y entrar'}
              </Button>
              <Button type="button" variant="ghost" onClick={logout} className="w-full text-white/70 hover:bg-white/10 hover:text-white">
                <LogOut className="mr-2 h-4 w-4" />
                Salir
              </Button>
            </form>
          </CardContent>
        </Card>
      </main>
    </div>
  );
}

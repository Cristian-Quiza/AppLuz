import sys
import os
from datetime import datetime

backend_dir = os.path.abspath(os.path.dirname(__file__))
sys.path.insert(0, backend_dir)

from app.db.database import SessionLocal
from app.models.models import Vivienda, Factura
from app.services.factura_service import FacturaService
from app.services.configuracion_service import ConfiguracionService
from app.schemas.schemas import LecturaCreate

now = datetime.now()
ano = now.year
nmes = now.month

print('Using DB at', os.path.abspath(os.path.join(backend_dir, '..', 'portales_facturacion.db')))
print('Period:', ano, str(nmes).zfill(2))

with SessionLocal() as db:
    # Mostrar configuración de costo_alumbrado y tarifa
    config_alumbrado = ConfiguracionService.get_configuracion_valor(db, 'costo_alumbrado', ano, str(nmes).zfill(2))
    config_seguridad = ConfiguracionService.get_configuracion_valor(db, 'costo_seguridad', ano, str(nmes).zfill(2))
    config_toma = ConfiguracionService.get_configuracion_valor(db, 'costo_toma_lectura', ano, str(nmes).zfill(2))
    config_admin = ConfiguracionService.get_configuracion_valor(db, 'costo_administracion', ano, str(nmes).zfill(2))
    tarifa = FacturaService.get_tarifa(db, ano, nmes)
    efectiva = FacturaService.get_tarifa_efectiva(db, ano, nmes)

    print('Config costo_alumbrado:', config_alumbrado)
    print('Config costo_seguridad:', config_seguridad)
    print('Config costo_toma_lectura:', config_toma)
    print('Config costo_administracion:', config_admin)
    print('Tarifa row:', None if tarifa is None else {
        'costo_kwh_subsidiado': tarifa.costo_kwh_subsidiado,
        'costo_kwh_pleno': tarifa.costo_kwh_pleno,
        'consumo_tope_subsidiado': tarifa.consumo_tope_subsidiado,
        'cargo_alumbrado': tarifa.cargo_alumbrado,
        'cargo_seguridad': tarifa.cargo_seguridad,
        'cargo_toma_lectura': tarifa.cargo_toma_lectura,
        'cargo_administracion': tarifa.cargo_administracion,
    })
    print('Tarifa efectiva:', None if efectiva is None else {
        'costo_kwh_subsidiado': efectiva.costo_kwh_subsidiado,
        'costo_kwh_pleno': efectiva.costo_kwh_pleno,
        'consumo_tope_subsidiado': efectiva.consumo_tope_subsidiado,
        'cargo_alumbrado': efectiva.cargo_alumbrado,
        'cargo_seguridad': efectiva.cargo_seguridad,
        'cargo_toma_lectura': efectiva.cargo_toma_lectura,
        'cargo_administracion': efectiva.cargo_administracion,
    })

    vivienda = db.query(Vivienda).filter(Vivienda.tiene_alumbrado == True).first()
    if not vivienda:
        raise SystemExit('No hay vivienda con alumbrado en la base de datos')
    print('Vivienda id:', vivienda.id, 'tiene_alumbrado:', vivienda.tiene_alumbrado)

    factura = db.query(Factura).filter(Factura.vivienda_id == vivienda.id, Factura.ano == ano, Factura.mes == nmes).first()
    if factura:
        print('Existing factura:', {
            'id': factura.id,
            'cargo_alumbrado': factura.cargo_alumbrado,
            'cargo_seguridad': factura.cargo_seguridad,
            'cargo_toma_lectura': factura.cargo_toma_lectura,
            'cargo_administracion': factura.cargo_administracion,
            'subtotal': factura.subtotal,
            'total': factura.total,
        })
    else:
        print('No factura existente para la vivienda y periodo. Creando lectura de prueba...')
        lectura = LecturaCreate(
            vivienda_id=vivienda.id,
            ano=ano,
            mes=nmes,
            lectura_actual=50.0,
            lectura_anterior=0.0,
            sincronizado=True,
            offline_id='test-alumbrado',
            estado='facturada'
        )
        lectura_obj = FacturaService.create_lectura(db, lectura, usuario_id=1, generar_factura=True)
        factura = db.query(Factura).filter(Factura.vivienda_id == vivienda.id, Factura.ano == ano, Factura.mes == nmes).first()
        print('Factura created for period:', {
            'vivienda_id': vivienda.id,
            'ano': ano,
            'mes': nmes,
            'factura_id': getattr(factura, 'id', None),
        })
        if factura:
            print('Created factura cargos:', {
                'cargo_alumbrado': factura.cargo_alumbrado,
                'cargo_seguridad': factura.cargo_seguridad,
                'cargo_toma_lectura': factura.cargo_toma_lectura,
                'cargo_administracion': factura.cargo_administracion,
                'subtotal': factura.subtotal,
                'total': factura.total,
            })

    if factura:
        print('Final factura cargo_alumbrado:', factura.cargo_alumbrado)
        print('Final factura cargo_seguridad:', factura.cargo_seguridad)
        print('Final factura cargo_toma_lectura:', factura.cargo_toma_lectura)
        print('Final factura cargo_administracion:', factura.cargo_administracion)

import type { Models } from '../../prisma/contract';

export type StockQuantity = Models.public_MovimientoDetalles['cantidad'];
export type StockMinimo = Models.public_Stock['stockMinimoSector'];

export interface StockEvaluationEvent {
  movimientoId: Models.public_Movimientos['id'];
  productoId: Models.public_MovimientoDetalles['productoId'];
  sectorId: Models.public_MovimientoDetalles['sectorId'];
  loteId: Models.public_MovimientoDetalles['loteId'];
  cantidadAnterior: Models.public_MovimientoDetalles['cantidadAnterior'];
  cantidadResultante: Models.public_MovimientoDetalles['cantidadResultante'];
  stockTotal: StockQuantity;
  umbralMinimo: StockMinimo;
}

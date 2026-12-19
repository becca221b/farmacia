export type Centesimas = bigint;

export class DecimalInvalidoError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'DecimalInvalidoError';
  }
}

const FORMATO_DECIMAL = /^[+-]?\d+(\.\d{1,2})?$/;

function parseCentesimas(valor: string | number): {
  negativo: boolean;
  centesimas: Centesimas;
} {
  const texto = String(valor).trim();
  if (!FORMATO_DECIMAL.test(texto)) {
    throw new DecimalInvalidoError(`Decimal inválido: ${texto}`);
  }

  const negativo = texto.startsWith('-');
  const [entero, decimal = ''] = texto.replace(/^[+-]/, '').split('.');
  const centesimas =
    BigInt(entero) * 100n + BigInt((decimal + '00').slice(0, 2));

  return { negativo, centesimas };
}

export function aCentesimas(valor: string | number): Centesimas {
  const { negativo, centesimas } = parseCentesimas(valor);
  return negativo ? -centesimas : centesimas;
}

export function aDecimal(valor: Centesimas): string {
  const negativo = valor < 0n;
  const absoluto = negativo ? -valor : valor;
  const centesimas = absoluto % 100n;

  return `${negativo ? '-' : ''}${absoluto / 100n}.${centesimas
    .toString()
    .padStart(2, '0')}`;
}

export function esEntero(valor: Centesimas): boolean {
  return valor % 100n === 0n;
}

export function validarFraccionamiento(
  cantidad: string,
  admiteFraccion: boolean,
): void {
  let centesimas: Centesimas;
  try {
    centesimas = aCentesimas(cantidad);
  } catch {
    throw new DecimalInvalidoError(`Cantidad inválida: ${cantidad}`);
  }

  if (centesimas <= 0n) {
    throw new DecimalInvalidoError('La cantidad debe ser mayor a 0');
  }

  if (!admiteFraccion && !esEntero(centesimas)) {
    throw new DecimalInvalidoError(
      'El producto no admite fraccionamiento: la cantidad debe ser entera',
    );
  }
}

export function sumar(a: string, b: string): string {
  return aDecimal(aCentesimas(a) + aCentesimas(b));
}

export function restar(a: string, b: string): string {
  return aDecimal(aCentesimas(a) - aCentesimas(b));
}

export function multiplicarPorSigno(
  cantidad: string,
  signo: 1 | -1,
): string {
  const centesimas = aCentesimas(cantidad);
  return aDecimal(signo === 1 ? centesimas : -centesimas);
}

export function comparar(a: string, b: string): -1 | 0 | 1 {
  const centesimasA = aCentesimas(a);
  const centesimasB = aCentesimas(b);

  if (centesimasA < centesimasB) return -1;
  if (centesimasA > centesimasB) return 1;
  return 0;
}

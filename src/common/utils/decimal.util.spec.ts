import {
  aCentesimas,
  aDecimal,
  comparar,
  DecimalInvalidoError,
  esEntero,
  multiplicarPorSigno,
  restar,
  sumar,
  validarFraccionamiento,
} from './decimal.util';

describe('decimal.util', () => {
  describe('aCentesimas', () => {
    it('convierte decimales a centésimas exactas', () => {
      expect(aCentesimas('12.5')).toBe(1250n);
      expect(aCentesimas('0.25')).toBe(25n);
      expect(aCentesimas('-3.00')).toBe(-300n);
      expect(aCentesimas('0.00')).toBe(0n);
      expect(aCentesimas('  10.05  ')).toBe(1005n);
      expect(aCentesimas(12.5)).toBe(1250n);
    });

    it('rechaza valores con más de 2 decimales o formato inválido', () => {
      expect(() => aCentesimas('1.234')).toThrow(DecimalInvalidoError);
      expect(() => aCentesimas('')).toThrow(DecimalInvalidoError);
      expect(() => aCentesimas('abc')).toThrow(DecimalInvalidoError);
      expect(() => aCentesimas('1e3')).toThrow(DecimalInvalidoError);
      expect(() => aCentesimas('1,5')).toThrow(DecimalInvalidoError);
      expect(() => aCentesimas(Number.NaN)).toThrow(DecimalInvalidoError);
      expect(() => aCentesimas(Number.POSITIVE_INFINITY)).toThrow(
        DecimalInvalidoError,
      );
      expect(() => aCentesimas(0.1 + 0.2)).toThrow(DecimalInvalidoError);
    });
  });

  describe('aDecimal', () => {
    it('convierte centésimas a string decimal con 2 decimales', () => {
      expect(aDecimal(1250n)).toBe('12.50');
      expect(aDecimal(-25n)).toBe('-0.25');
      expect(aDecimal(0n)).toBe('0.00');
      expect(aDecimal(-300n)).toBe('-3.00');
    });
  });

  describe('esEntero', () => {
    it('detecta valores enteros en centésimas', () => {
      expect(esEntero(100n)).toBe(true);
      expect(esEntero(-300n)).toBe(true);
      expect(esEntero(0n)).toBe(true);
      expect(esEntero(1250n)).toBe(false);
      expect(esEntero(-25n)).toBe(false);
    });
  });

  describe('validarFraccionamiento', () => {
    it('acepta cantidades válidas según admite_fraccion', () => {
      expect(() => validarFraccionamiento('1.5', true)).not.toThrow();
      expect(() => validarFraccionamiento('2', false)).not.toThrow();
      expect(() => validarFraccionamiento('2.00', false)).not.toThrow();
    });

    it('rechaza fracciones cuando el producto no admite fraccionamiento', () => {
      expect(() => validarFraccionamiento('1.5', false)).toThrow(
        DecimalInvalidoError,
      );
      expect(() => validarFraccionamiento('0.01', false)).toThrow(
        'El producto no admite fraccionamiento: la cantidad debe ser entera',
      );
    });

    it('rechaza cantidades inválidas, cero y negativas', () => {
      expect(() => validarFraccionamiento('abc', true)).toThrow(
        DecimalInvalidoError,
      );
      expect(() => validarFraccionamiento('1.234', true)).toThrow(
        DecimalInvalidoError,
      );
      expect(() => validarFraccionamiento('0', true)).toThrow(
        'La cantidad debe ser mayor a 0',
      );
      expect(() => validarFraccionamiento('-1', true)).toThrow(
        'La cantidad debe ser mayor a 0',
      );
    });
  });

  describe('operaciones decimales', () => {
    it('suma sin errores de punto flotante', () => {
      expect(sumar('100.10', '0.20')).toBe('100.30');
      expect(sumar('0.1', '0.2')).toBe('0.30');
      expect(sumar('-1.25', '2.50')).toBe('1.25');
    });

    it('resta y devuelve string decimal', () => {
      expect(restar('5.00', '7.25')).toBe('-2.25');
      expect(restar('10', '0.10')).toBe('9.90');
    });

    it('multiplica por signo conservando 2 decimales', () => {
      expect(multiplicarPorSigno('5.00', -1)).toBe('-5.00');
      expect(multiplicarPorSigno('5.00', 1)).toBe('5.00');
      expect(multiplicarPorSigno('0.25', -1)).toBe('-0.25');
    });

    it('compara decimales sin orden lexicográfico', () => {
      expect(comparar('10', '9')).toBe(1);
      expect(comparar('9', '10')).toBe(-1);
      expect(comparar('1.20', '1.2')).toBe(0);
      expect(comparar('-1', '0')).toBe(-1);
      expect(comparar('0.30', '0.3')).toBe(0);
    });
  });
});

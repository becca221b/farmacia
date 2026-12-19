# Common

## Decimales `NUMERIC(12,2)`

No usar `number`, `parseFloat`, `Number()` ni `toFixed()` para cantidades, stock, montos o umbrales. El codec `pg/numeric` devuelve strings decimales y la aritmética debe ser exacta.

Usar `src/common/utils/decimal.util.ts`:

- `aCentesimas` / `aDecimal` para convertir entre string decimal y centésimas `BigInt`.
- `sumar`, `restar`, `multiplicarPorSigno` y `comparar` para operar sin pérdida ni comparación lexicográfica.
- `validarFraccionamiento` para exigir cantidades enteras cuando `admite_fraccion = FALSE`.
- `esEntero` para detectar valores sin componente fraccionario.

Los valores con más de 2 decimales se rechazan con `DecimalInvalidoError`; no se redondean silenciosamente.

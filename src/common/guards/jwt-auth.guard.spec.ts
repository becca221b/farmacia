import { UnauthorizedException } from '@nestjs/common';
import type { ExecutionContext } from '@nestjs/common';
import type { AuthUser } from '../types/auth-user';
import { JwtAuthGuard } from './jwt-auth.guard';

function ctx(user: AuthUser | undefined): ExecutionContext {
  return {
    switchToHttp: () => ({ getRequest: () => ({ user }) }),
  } as unknown as ExecutionContext;
}

const usuario: AuthUser = {
  id: 7,
  username: 'enf.uti',
  rol: 'Enfermería de Sector',
  permisos: ['CONSULTAR', 'MOVER_STOCK'],
  sectorPrincipalId: 6,
  debeCambiarPassword: false,
};

describe('JwtAuthGuard', () => {
  it('permite cuando la request ya tiene usuario autenticado', () => {
    expect(new JwtAuthGuard().canActivate(ctx(usuario))).toBe(true);
  });

  it('rechaza con 401 cuando no hay usuario', () => {
    expect(() => new JwtAuthGuard().canActivate(ctx(undefined))).toThrow(
      UnauthorizedException,
    );
  });
});

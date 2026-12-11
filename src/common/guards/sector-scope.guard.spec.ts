import { ExecutionContext, ForbiddenException, UnauthorizedException } from '@nestjs/common';
import type { AuthUser } from '../types/auth-user';
import { SectorScopeGuard } from './sector-scope.guard';

function ctx(user: AuthUser | undefined, body: Record<string, unknown> = {}) {
  return {
    switchToHttp: () => ({
      getRequest: () => ({ user, body }),
    }),
  } as unknown as ExecutionContext;
}

const enfermeria: AuthUser = {
  id: 2,
  username: 'enf',
  rol: 'Enfermería de Sector',
  permisos: ['CONSULTAR', 'MOVER_STOCK'],
  sectorPrincipalId: 6,
  debeCambiarPassword: false,
};

const farmacia: AuthUser = { ...enfermeria, rol: 'Personal de Farmacia' };

describe('SectorScopeGuard', () => {
  it('rejects unauthenticated users', () => {
    expect(() => new SectorScopeGuard().canActivate(ctx(undefined))).toThrow(
      UnauthorizedException,
    );
  });

  it('allows non-nursing roles regardless of sector', () => {
    const guard = new SectorScopeGuard();
    expect(
      guard.canActivate(ctx(farmacia, { sector_origen_id: 1 })),
    ).toBe(true);
  });

  it('allows nursing users whose sector matches sector_principal_id', () => {
    const guard = new SectorScopeGuard();
    expect(
      guard.canActivate(
        ctx(enfermeria, { sector_origen_id: 6, sector_destino_id: 6 }),
      ),
    ).toBe(true);
  });

  it('rejects nursing users acting on another sector', () => {
    const guard = new SectorScopeGuard();
    expect(() =>
      guard.canActivate(ctx(enfermeria, { sector_origen_id: 3 })),
    ).toThrow(ForbiddenException);
  });

  it('rejects nursing users without sector_principal_id', () => {
    const guard = new SectorScopeGuard();
    expect(() =>
      guard.canActivate(
        ctx({ ...enfermeria, sectorPrincipalId: null }, {}),
      ),
    ).toThrow(ForbiddenException);
  });
});

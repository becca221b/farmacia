import { ExecutionContext, ForbiddenException, UnauthorizedException } from '@nestjs/common';
import type { Reflector } from '@nestjs/core';
import type { AuthUser } from '../types/auth-user';
import { PERMISSIONS_KEY } from '../decorators/require-permissions.decorator';
import { PermissionsGuard } from './permissions.guard';

function ctx(user: AuthUser | undefined): ExecutionContext {
  return {
    getHandler: () => ({}),
    getClass: () => ({}),
    switchToHttp: () => ({
      getRequest: () => ({ user }),
    }),
  } as unknown as ExecutionContext;
}

const reflectorWith = (permissions: string[]) =>
  ({
    getAllAndOverride: (key: string) =>
      key === PERMISSIONS_KEY ? permissions : undefined,
  }) as unknown as Reflector;

const user = (permisos: string[]): AuthUser => ({
  id: 1,
  username: 'u',
  rol: 'Personal de Farmacia',
  permisos,
  sectorPrincipalId: null,
  debeCambiarPassword: false,
});

describe('PermissionsGuard', () => {
  it('allows when no permissions are required', () => {
    const guard = new PermissionsGuard(reflectorWith([]));
    expect(guard.canActivate(ctx(undefined))).toBe(true);
  });

  it('rejects unauthenticated users when permissions are required', () => {
    const guard = new PermissionsGuard(reflectorWith(['CONSULTAR']));
    expect(() => guard.canActivate(ctx(undefined))).toThrow(
      UnauthorizedException,
    );
  });

  it('allows when the user has all required permissions', () => {
    const guard = new PermissionsGuard(
      reflectorWith(['CONSULTAR', 'CREAR_EDITAR']),
    );
    expect(
      guard.canActivate(ctx(user(['CONSULTAR', 'CREAR_EDITAR', 'MOVER_STOCK']))),
    ).toBe(true);
  });

  it('rejects when a permission is missing', () => {
    const guard = new PermissionsGuard(reflectorWith(['AJUSTAR_STOCK']));
    expect(() => guard.canActivate(ctx(user(['CONSULTAR'])))).toThrow(
      ForbiddenException,
    );
  });
});

import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import type { AuthUser } from '../types/auth-user';

const ENFERMERIA_SECTOR = 'Enfermería de Sector';

@Injectable()
export class SectorScopeGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const request = context
      .switchToHttp()
      .getRequest<{
        user?: AuthUser;
        body?: Record<string, unknown>;
      }>();
    const user = request.user;
    if (!user) {
      throw new UnauthorizedException('Autenticación requerida');
    }
    if (user.rol !== ENFERMERIA_SECTOR) {
      return true;
    }
    if (user.sectorPrincipalId === null) {
      throw new ForbiddenException(
        'El usuario no tiene sector principal asignado',
      );
    }

    const body = request.body ?? {};
    const sectores = [
      body['sector_origen_id'],
      body['sector_destino_id'],
    ].filter((v): v is number => typeof v === 'number');

    if (sectores.some((s) => s !== user.sectorPrincipalId)) {
      throw new ForbiddenException(
        'El sector indicado no coincide con el sector principal del usuario',
      );
    }
    return true;
  }
}

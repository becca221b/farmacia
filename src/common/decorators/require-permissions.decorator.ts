import { SetMetadata } from '@nestjs/common';

export const PERMISSIONS_KEY = 'required_permissions';

export const RequirePermissions = (...permisos: string[]) =>
  SetMetadata(PERMISSIONS_KEY, permisos);

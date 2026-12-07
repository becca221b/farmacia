import type { AuthUser } from '../types/auth-user';
import type { PrismaTransaction } from './prisma-transaction';

export interface MovementContext {
  tx: PrismaTransaction;
  usuario: AuthUser;
  ipOrigen?: string | null;
}

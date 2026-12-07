import type { PostgresTransactionContext } from '@prisma/orm-postgres/runtime';
import type { Contract } from '../../prisma/contract';

export type PrismaTransaction = PostgresTransactionContext<Contract>;

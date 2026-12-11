import { Injectable, OnModuleInit, OnModuleDestroy } from '@nestjs/common';
import { db } from './db';

@Injectable()
export class PrismaService implements OnModuleInit, OnModuleDestroy {
  constructor() {
    // Prisma 8 doesn't need connection management like Prisma 7
  }

  async onModuleInit() {
    // Prisma 8 handles connections automatically
  }

  async onModuleDestroy() {
    // Prisma 8 handles disconnections automatically
  }
}

// Export the db instance for use in other services
export { db };
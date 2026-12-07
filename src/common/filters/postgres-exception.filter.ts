import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import { Response } from 'express';
import {
  SqlConnectionError,
  SqlQueryError,
} from '@prisma/orm-family-sql/errors';

interface PgErrorMapping {
  status: HttpStatus;
  code: string;
  message: string;
}

const PG_ERROR_MAP: Record<string, PgErrorMapping> = {
  '23505': {
    status: HttpStatus.CONFLICT,
    code: 'DUPLICATE_RESOURCE',
    message: 'La operación viola una restricción de unicidad',
  },
  '23503': {
    status: HttpStatus.BAD_REQUEST,
    code: 'INVALID_BATCH_PRODUCT_RELATION',
    message: 'Violación de integridad referencial',
  },
  '23514': {
    status: HttpStatus.UNPROCESSABLE_ENTITY,
    code: 'BUSINESS_RULE_VIOLATION',
    message: 'La operación viola una regla de negocio',
  },
  '23001': {
    status: HttpStatus.CONFLICT,
    code: 'IMMUTABLE_RECORD_VIOLATION',
    message:
      'El registro es inmutable: no se permiten modificaciones sobre historial',
  },
};

const SQLSTATE_PATTERN = /^[0-9A-Z]{5}$/;

function extractSqlState(exception: unknown): string | undefined {
  if (SqlQueryError.is(exception)) {
    return exception.sqlState;
  }
  if (exception instanceof Error && 'code' in exception) {
    const code = (exception as { code?: unknown }).code;
    if (typeof code === 'string' && SQLSTATE_PATTERN.test(code)) {
      return code;
    }
  }
  return undefined;
}

function extractPgDetails(exception: unknown): Record<string, unknown> {
  if (SqlQueryError.is(exception)) {
    return {
      ...(exception.constraint !== undefined && {
        constraint: exception.constraint,
      }),
      ...(exception.table !== undefined && { table: exception.table }),
      ...(exception.detail !== undefined && { detail: exception.detail }),
    };
  }
  return {};
}

@Catch()
export class PostgresExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(PostgresExceptionFilter.name);

  catch(exception: unknown, host: ArgumentsHost): void {
    const ctx = host.switchToHttp();
    const response = ctx.getResponse<Response>();

    if (exception instanceof HttpException) {
      const status = exception.getStatus();
      const body = exception.getResponse();
      response.status(status).json(
        typeof body === 'object' && body !== null
          ? { statusCode: status, ...(body as Record<string, unknown>) }
          : { statusCode: status, message: body },
      );
      return;
    }

    const sqlState = extractSqlState(exception);
    const mapping = sqlState !== undefined ? PG_ERROR_MAP[sqlState] : undefined;

    if (mapping) {
      response.status(mapping.status).json({
        statusCode: mapping.status,
        code: mapping.code,
        message: mapping.message,
        sqlState,
        ...(exception instanceof Error && { pgMessage: exception.message }),
        ...extractPgDetails(exception),
      });
      return;
    }

    if (SqlConnectionError.is(exception)) {
      this.logger.error('Database connection error', exception.stack);
      response.status(HttpStatus.SERVICE_UNAVAILABLE).json({
        statusCode: HttpStatus.SERVICE_UNAVAILABLE,
        code: 'DATABASE_UNAVAILABLE',
        message: 'El servicio de base de datos no está disponible',
      });
      return;
    }

    this.logger.error(
      'Unhandled exception',
      exception instanceof Error ? exception.stack : String(exception),
    );
    response.status(HttpStatus.INTERNAL_SERVER_ERROR).json({
      statusCode: HttpStatus.INTERNAL_SERVER_ERROR,
      code: 'INTERNAL_SERVER_ERROR',
      message: 'Error interno del servidor',
    });
  }
}

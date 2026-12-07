export interface AuthUser {
  id: number;
  username: string;
  rol: string;
  permisos: string[];
  sectorPrincipalId: number | null;
  debeCambiarPassword: boolean;
}

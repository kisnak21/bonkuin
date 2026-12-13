export interface AuthUser {
  id: number;
  name: string;
  email: string;
}

export class AuthNotImplementedError extends Error {
  readonly code = "NOT_IMPLEMENTED";

  constructor(methodName: string) {
    super(`Auth helper '${methodName}' is not implemented in scaffold phase.`);
    this.name = "AuthNotImplementedError";
  }
}

export async function hashPassword(password: string): Promise<string> {
  void password;
  throw new AuthNotImplementedError("hashPassword");
}

export async function verifyPassword(
  password: string,
  storedHash: string,
): Promise<boolean> {
  void password;
  void storedHash;
  throw new AuthNotImplementedError("verifyPassword");
}

export function generateApiToken(): string {
  throw new AuthNotImplementedError("generateApiToken");
}

export function hashToken(token: string): string {
  void token;
  throw new AuthNotImplementedError("hashToken");
}

export async function authenticateRequest(
  request: Request,
): Promise<AuthUser | null> {
  void request;
  throw new AuthNotImplementedError("authenticateRequest");
}

export const allowedOrigins = new Set(['https://skojapan.com', 'https://www.skojapan.com']);
export function validInvite(value: unknown): value is string {
  return typeof value === 'string' && /^(?:[0-9a-f]{48}|[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12})$/.test(value);
}
export function verifiedGoogleIdentity(payload: Record<string, unknown>) {
  if (payload.email_verified !== true || typeof payload.sub !== 'string' ||
      !/^[0-9]{1,32}$/.test(payload.sub) || typeof payload.email !== 'string' ||
      payload.email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(payload.email)) {
    throw new Error('google_identity_invalid');
  }
  return { subject: payload.sub, email: payload.email.toLowerCase() };
}
export function membershipMatches(value: unknown, email: string): boolean {
  if (!value || typeof value !== 'object') return false;
  const member = value as { preferredMemberKey?: { id?: string }; roles?: { name?: string }[] };
  return member.preferredMemberKey?.id?.toLowerCase() === email.toLowerCase() &&
    !!member.roles?.some(role => role.name === 'MEMBER' || role.name === 'OWNER' || role.name === 'MANAGER');
}

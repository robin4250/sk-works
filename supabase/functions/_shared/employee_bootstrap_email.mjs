// The address is an internal Auth login identifier. It cannot receive mail.
export async function employeeBootstrapEmail(companyId, phone, secret) {
  if (!/^[a-f0-9-]{36}$/i.test(companyId) ||
      !/^\+81(?:70|80|90)\d{8}$/.test(phone) ||
      typeof secret !== 'string' || secret.length < 32) {
    throw new Error('Employee bootstrap unavailable');
  }
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    'raw', encoder.encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign'],
  );
  const digest = await crypto.subtle.sign('HMAC', key, encoder.encode(`${companyId.toLowerCase()}:${phone}`));
  const identifier = Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, '0')).join('');
  return `${identifier}@employee-login.sko.invalid`;
}

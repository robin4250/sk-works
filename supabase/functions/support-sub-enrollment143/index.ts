import { supportEnrollmentHandler143 } from './handler.mjs';
Deno.serve(supportEnrollmentHandler143({baseUrl:Deno.env.get('SUPABASE_URL'),publicKey:Deno.env.get('SUPABASE_ANON_KEY'),serviceKey:Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')}));

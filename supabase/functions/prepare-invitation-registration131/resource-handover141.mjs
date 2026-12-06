// Server-only. No file contents, source paths, or service credentials are returned
// to the registering person. The database fixes every source/destination pair.
export async function prepareResourceHandover141({rpc, requestFetch, origin, serviceHeaders, code, phone, context}) {
  if (context.kind !== 'sko') return;
  const plan = await rpc('plan_prepared_resource_handover141', {p_code: code, p_phone: phone});
  if (plan?.required === false) return;
  if (plan?.required !== true || plan.invitation_id !== context.id ||
      !/^[0-9a-f-]{36}$/.test(plan.job_id ?? '') || !Array.isArray(plan.files) || plan.files.length > 256) {
    throw Error('handover_unconfirmed');
  }
  const paths = new Set();
  for (const file of plan.files) {
    const prefix = `${plan.target_company_id}/${plan.target_worker_id}/`;
    if (!['qualification-certificates', 'worker-documents'].includes(file.bucket) ||
        typeof file.source_path !== 'string' || typeof file.target_path !== 'string' ||
        !file.source_path.startsWith(`${plan.source_company_id}/${plan.source_worker_id}/`) ||
        !file.target_path.startsWith(prefix) || file.target_path === file.source_path ||
        [file.source_path, file.target_path].some(p => p.includes('\\') || p.split('/').some(s => !s || s === '.' || s === '..')) ||
        paths.has(`${file.bucket}/${file.target_path}`) || typeof file.copy_needed !== 'boolean') {
      throw Error('handover_unconfirmed');
    }
    paths.add(`${file.bucket}/${file.target_path}`);
  }
  for (const file of plan.files) {
    if (!file.copy_needed) continue;
    const copied = await requestFetch(`${origin}/storage/v1/object/copy`, {
      method: 'POST', headers: serviceHeaders,
      body: JSON.stringify({bucketId: file.bucket, sourceKey: file.source_path, destinationKey: file.target_path}),
      redirect: 'error', signal: AbortSignal.timeout(15000),
    });
    // An uncertain acknowledgement never causes an overwrite, delete, or a new
    // destination. A later invocation reads the same job and checks the object.
    if (!copied.ok) throw Error('handover_unconfirmed');
  }
  const receipt = await rpc('verify_prepared_resource_handover141', {p_code: code, p_phone: phone, p_job_id: plan.job_id});
  if (receipt?.ready !== true || receipt.job_id !== plan.job_id || receipt.invitation_id !== context.id) {
    throw Error('handover_unconfirmed');
  }
}

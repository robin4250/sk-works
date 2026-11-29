import{base64Bytes107,bytesBase64107,sha107,RenderDenied107}from'./renderer.mjs';
export const aggregateVersion111='sko-trusted-aggregate111-v1';
const fail=s=>{throw new RenderDenied107(s);};
export async function renderAggregate111(input,PDFDocument){
 if(input?.ready!==true||!Array.isArray(input.role_documents)||input.role_documents.length>60||!/^[a-f0-9]{64}$/.test(input.source_manifest_sha256??''))fail('aggregate_input_invalid');
 const docs=[{pdf_base64:input.employee_pdf_base64,pdf_sha256:input.employee_pdf_sha256,name:'employee-receipt.pdf'},...input.role_documents.map((d,i)=>({...d,name:`independent-role-receipt-${i+1}.pdf`}))];
 const out=await PDFDocument.create();let totalPages=0,totalBytes=0;
 for(const d of docs){const bytes=base64Bytes107(d.pdf_base64);totalBytes+=bytes.length;if(totalBytes>40000000||await sha107(bytes)!==d.pdf_sha256)fail('aggregate_source_mismatch');
  let pdf;try{pdf=await PDFDocument.load(bytes,{ignoreEncryption:false,updateMetadata:false});}catch{fail('aggregate_source_unreadable');}
  totalPages+=pdf.getPageCount();if(totalPages>250)fail('aggregate_page_limit');
  for(const page of await out.copyPages(pdf,pdf.getPageIndices()))out.addPage(page);
  // Original receipt bytes remain immutable in private server records. The
  // combined viewer PDF carries their hashes rather than duplicating them.
 }
 await out.attach(new TextEncoder().encode(JSON.stringify(input.source_manifest,null,2)),'complete-registration-manifest.json',{mimeType:'application/json'});
 await compactFonts111(out);
 out.setTitle('SKO 必要な署名者の手続きが完了した書類');out.setCreator('SKO');out.setProducer(aggregateVersion111);
 const bytes=await out.save();if(bytes.length>20971520)fail('aggregate_output_too_large');
 return{bytes,pdf_sha256:await sha107(bytes),renderer_version:aggregateVersion111,expected_source_manifest_sha256:input.source_manifest_sha256};
}
export function createAggregate111(rpc,PDFDocument){
 return async auth=>{
  const params={p_company_id:auth.company_id,p_capture_kind:auth.capture_kind,p_capture_id:auth.capture_id,p_render_token:auth.render_token};
  const input=await rpc({...params,p_action:'read'});
  if(input.already_committed===true||input.ready===false)return input;
  const out=await renderAggregate111(input,PDFDocument);
  return rpc({...params,p_action:'commit',p_value:{renderer_version:aggregateVersion111,expected_source_manifest_sha256:out.expected_source_manifest_sha256,pdf_base64:bytesBase64107(out.bytes),pdf_sha256:out.pdf_sha256}});
 };
}

// Full embedded Noto fonts have identical glyph programs, encoding and Unicode
// maps across our trusted receipts. Share only semantically identical fonts,
// then remove unreachable copied objects to avoid one full CJK font per signer.
async function compactFonts111(pdf){
 const ctx=pdf.context,seen=new Map(),programs=new Map();
 const key=(dict,name)=>dict?.keys?.().find(k=>k.toString()===`/${name}`);
 const get=(dict,name)=>{const k=key(dict,name);return k?dict.get(k):null;};
 const resolve=v=>v?ctx.lookup(v):null;
 for(const page of pdf.getPages()){
  const fonts=resolve(get(page.node.Resources(),'Font'));if(!fonts?.entries)continue;
  for(const[name,ref]of fonts.entries()){
   const f=resolve(ref);if(resolve(get(f,'Subtype'))?.toString()!=='/Type0')continue;
   const children=resolve(get(f,'DescendantFonts')),desc=children?.asArray?resolve(children.asArray()[0]):null;
   const descriptor=resolve(get(desc,'FontDescriptor')),program=resolve(get(descriptor,'FontFile2')),unicode=resolve(get(f,'ToUnicode'));
   if(!program?.getContents||!unicode?.getContents)continue;
   const programHash=await sha107(program.getContents()),programKey=key(descriptor,'FontFile2');
   if(programs.has(programHash))descriptor.set(programKey,programs.get(programHash));else programs.set(programHash,descriptor.get(programKey));
   const identity=[await sha107(program.getContents()),await sha107(unicode.getContents()),resolve(get(f,'Encoding'))?.toString(),resolve(get(desc,'W'))?.toString(),resolve(get(desc,'DW'))?.toString(),resolve(get(desc,'CIDToGIDMap'))?.toString(),resolve(get(desc,'CIDSystemInfo'))?.toString()].join('|');
   if(seen.has(identity))fonts.set(name,seen.get(identity));else seen.set(identity,ref);
  }
 }
 const live=new Set(),direct=new WeakSet();
 function visit(value){
  if(!value||typeof value!=='object')return;
  if(value.constructor?.name==='PDFRef'){const id=value.toString();if(live.has(id))return;live.add(id);visit(ctx.lookup(value));return;}
  if(direct.has(value))return;direct.add(value);
  if(value.dict)visit(value.dict);
  if(value.asArray)for(const child of value.asArray())visit(child);
  else if(value.entries)for(const[,child]of value.entries())visit(child);
 }
 for(const value of Object.values(ctx.trailerInfo))visit(value);visit(pdf.catalog);
 for(const[ref]of ctx.enumerateIndirectObjects())if(!live.has(ref.toString()))ctx.delete(ref);
}

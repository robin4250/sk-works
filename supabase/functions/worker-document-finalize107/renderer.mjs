// Trusted rendering consumes only immutable server snapshots. The tablet never
// supplies a document, layout, employee name, or company-authored contract text.
export const rendererVersion107 = 'sko-trusted-render107-v1';
export class RenderDenied107 extends Error {}
const fail = (s) => { throw new RenderDenied107(s); };
export function base64Bytes107(s) {
  if (typeof s !== 'string' || s.length > 30000000) fail('invalid_binary');
  let v; try { v = atob(s.replace(/\s/g, '')); } catch { fail('invalid_binary'); }
  return Uint8Array.from(v, c => c.charCodeAt(0));
}
export function bytesBase64107(bytes) {
  const chunks=[]; for(let i=0;i<bytes.length;i+=16384) chunks.push(String.fromCharCode(...bytes.subarray(i,i+16384)));
  return btoa(chunks.join(''));
}
export async function sha107(bytes) {
  return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', bytes)), v=>v.toString(16).padStart(2,'0')).join('');
}
const number = v => typeof v === 'number' && Number.isFinite(v);
export function displayText136(element,text) {
 if(text && element.field==='worker.name' && ['required-employment35-worker-name','required-employmentStandard-worker-name'].includes(element.id))return `${text}　殿`;
 if(text && (element.id.startsWith('original02-company-')||element.id.startsWith('original03-company-')||element.id.startsWith('original06-company-')||element.id.startsWith('original08-company-')) && element.field==='company.representative_name')return `${text}　殿`;
 if(text && element.id.startsWith('original05-company-') && element.field==='company.representative_name')return `${text}　様`;
 if(text && (element.id.startsWith('original07-company-')||element.id.startsWith('original09-company-'))){
  if(element.field==='company.postal_code'){
   const digits=text.replace(/[〒\s-]/g,'');
   return /^\d{7}$/.test(digits)?`〒${digits.slice(0,3)}-${digits.slice(3)}`:(text.startsWith('〒')?text:`〒${text}`);
  }
  if(element.field==='company.address')return text.replaceAll('-','−');
 }
 if(text && /^(employment35|employmentStandard)-company-/.test(element.id)) {
  if(element.field==='company.postal_code')return `〒 ${text}`;
  if(element.field==='company.phone')return `TEL ${text}`;
  if(element.field==='company.representative_name')return element.id.endsWith('representative-bottom')?`代表者名　　${text}`:`代表者名　${text}`;
 }
 return displayDate121(element,text);
}
export function displayDate121(element, text) {
 if(element.field!=='worker.hire_date')return text;
 const match=/^(\d{4})-(\d{2})-(\d{2})$/.exec(text);if(!match)return text;
 const [year,month,day]=match.slice(1).map(Number),date=new Date(text+'T00:00:00Z');
 if(!Number.isFinite(date.getTime())||date.getUTCFullYear()!==year||date.getUTCMonth()+1!==month||date.getUTCDate()!==day||text<'2019-05-01')return text;
 let display=date;
 if(element.id==='original08-employment_end_month'){
  const last=new Date(Date.UTC(year,month+6,0));
  const boundary=day<=last.getUTCDate()?new Date(Date.UTC(year,month+5,day)):new Date(Date.UTC(year,month+6,1));
  display=new Date(boundary.getTime()-86400000);
 }
 const displayYear=display.getUTCFullYear();
 const eraMonth=`令和${displayYear===2019?'元':displayYear-2018}年${display.getUTCMonth()+1}月`;
 return element.id==='original06-transfer_start_month'?`${eraMonth}分の賃金支払いから`:`${eraMonth}${display.getUTCDate()}日`;
}
export function alignedTextX118(element,lineWidth){
 const align=element.text_align??'left';
 if(!['left','right','center'].includes(align)||!number(lineWidth)||lineWidth<0||lineWidth>element.width+.01)fail('text_alignment_invalid');
 return element.x+(align==='right'?element.width-lineWidth:align==='center'?(element.width-lineWidth)/2:0);
}
function wrap(text,font,size,width){
 const lines=[];
 for(const paragraph of text.split('\n')){
  let line='';for(const ch of Array.from(paragraph)){
   if(font.widthOfTextAtSize(ch,size)>width)fail('text_outside_field');
   if(line && font.widthOfTextAtSize(line+ch,size)>width){lines.push(line);line=ch;}else line+=ch;
  }lines.push(line);
 }return lines;
}
function strokeLines(page,strokes,area){
 let total=0;let minX=1,maxX=0,minY=1,maxY=0;
 if(!Array.isArray(strokes)||!strokes.length||strokes.length>256)fail('signature_invalid');
 for(const s of strokes){
  if(!Array.isArray(s)||s.length<2||s.length>4096)fail('signature_invalid');
  for(const p of s){
   if(!p||!number(p.x)||!number(p.y)||p.x<0||p.x>1||p.y<0||p.y>1)fail('signature_invalid');
   minX=Math.min(minX,p.x);maxX=Math.max(maxX,p.x);minY=Math.min(minY,p.y);maxY=Math.max(maxY,p.y);if(++total>20000)fail('signature_invalid');
  }
  for(let i=1;i<s.length;i++) page.drawLine({start:{x:area.x+s[i-1].x*area.w,y:area.y+(1-s[i-1].y)*area.h},end:{x:area.x+s[i].x*area.w,y:area.y+(1-s[i].y)*area.h},thickness:1.2});
 }
 if(total<12||maxX-minX<.035||maxY-minY<.025)fail('signature_blank');
}
export async function renderFinalBundle107(input, PDFDocument, fontkit, fontBytes,options={}){
 if(!input||!Array.isArray(input.documents)||input.documents.length<1||input.documents.length>20)fail('bundle_invalid');
 if(!/^[0-9a-f]{64}$/.test(input.capture_manifest_sha256||'')||!input.capture_manifest||!input.bundle_manifest)fail('manifest_invalid');
 const out=await PDFDocument.create();out.registerFontkit(fontkit);const font=await out.embedFont(fontBytes,{subset:false});
 let totalPages=0;const records=[];
 for(let d=0;d<input.documents.length;d++){
  const item=input.documents[d],original=base64Bytes107(item.original_pdf_base64);
  if(await sha107(original)!==item.manifest?.source_sha256)fail('original_hash_mismatch');
  if(!Array.isArray(item.layout)||!item.values||typeof item.values!=='object'||Array.isArray(item.values))fail('layout_invalid');
  const policy=item.field_policy;
  if(policy?.reviewed!==true||!Array.isArray(policy.fields)||!Array.isArray(policy.signer_roles))fail('policy_unreviewed');
  const approved=new Map(policy.fields.map(f=>[f.key,f]));if(approved.size!==policy.fields.length)fail('policy_invalid');
  for(const [key,val]of Object.entries(item.values))if(!approved.has(key)||typeof val!=='string')fail('values_invalid');
  let source;try{source=await PDFDocument.load(original,{ignoreEncryption:false,updateMetadata:false});}catch{fail('original_unreadable');}
  if(source.getPageCount()<1||totalPages+source.getPageCount()>100)fail('page_limit');
  const pages=await out.copyPages(source,source.getPageIndices());for(const p of pages)out.addPage(p);totalPages+=pages.length;
  for(const e of item.layout){
   if(e.kind!=='text')fail('company_stamp_requires_flattened_source');
   const {x,y,width,height,page,font_size,rotation}=e;
   if(![x,y,width,height,font_size,rotation].every(number)||!Number.isInteger(page)||page<0||page>=pages.length||x<0||y<0||width<=0||height<=0||font_size<=0||rotation!==0)fail('layout_invalid');
   const paper=pages[page],size=paper.getSize();if(x+width>size.width+.01||y+height>size.height+.01)fail('layout_outside_page');
   const text=approved.has(e.id)?(item.values[e.id]??''):(e.text??'');if(typeof text!=='string'||text.length>4000)fail('text_invalid');
   const lines=wrap(displayText136(e,text),font,font_size,width),lineHeight=font_size*1.2;
   if(lines.length*lineHeight>height+.01)fail('text_outside_field');
   lines.forEach((line,i)=>{const textX=alignedTextX118(e,font.widthOfTextAtSize(line,font_size));if(line)paper.drawText(line,{x:textX,y:size.height-y-font_size-i*lineHeight,font,size:font_size});});
  }
  if(options.role){for(const e of item.layout){if(e.field===`${options.role}.signature`){const paper=pages[e.page],size=paper.getSize();strokeLines(paper,input.final_strokes,{x:e.x,y:size.height-e.y-e.height,w:e.width,h:e.height});}}}
  await out.attach(original,`original-document-${d+1}.pdf`,{mimeType:'application/pdf',description:'Immutable original source PDF'});
  records.push({version_id:item.version_id,requirement_id:item.requirement_id,source_sha256:item.manifest.source_sha256,manifest_sha256:item.manifest_sha256});
 }
 // Signature is freshly rendered from the validated canonical pen strokes.
 // The supplied PNG is retained as capture evidence, not trusted for appearance.
 const receipt=out.addPage([595.28,841.89]);
 const text=(s,y,size=11)=>receipt.drawText(s,{x:42,y,font,size});
 const roleLabel=options.role?({guarantor:'保証人',guardian:'親権者等',company:'会社発行者'}[options.role]):null;
 text(roleLabel?`${roleLabel}の内容確認と署名`:'書類確認と本人の本サイン',790,18);
 const name=options.role?input.capture_manifest?.declared_identity?.name:input.documents[0].manifest?.identity_snapshot?.['worker.name'];
 if(typeof name!=='string'||!name.trim())fail('signer_identity_missing');
 const nameLines=wrap(name,font,14,500);if(nameLines.length>2)fail('signer_name_overflow');nameLines.forEach((s,i)=>text(s,750-i*18,14));
 text(roleLabel?`対象書類を確認し、${roleLabel}本人が会社の端末で署名しました。`:'対象書類と入力内容を確認し、本人が会社の端末で署名しました。',roleLabel?660:690,10);
 if(options.role){const identity=input.capture_manifest.declared_identity;const detail=[identity.address,identity.relationship].filter(Boolean).join('  ');const lines=wrap(detail,font,9,500);if(lines.length>3)fail('signer_identity_overflow');lines.forEach((line,i)=>text(line,710-i*11,9));}
 text('端末の操作担当と本人の承認記録は別に保存されます。',roleLabel?641:671,10);
 let y=roleLabel?610:640;for(const r of records){text(`確認対象の書類版 ${r.version_id}`,y,8);y-=14;}
 if(y<340)fail('receipt_overflow');
 receipt.drawRectangle({x:42,y:150,width:510,height:170,borderWidth:.7,borderColor:{type:'RGB',red:.2,green:.2,blue:.2},color:{type:'RGB',red:1,green:1,blue:1}});
 strokeLines(receipt,input.final_strokes,{x:52,y:160,w:490,h:150});
 text('保存時刻はサーバーの登録記録で確認できます。',127,9);
 text(`署名記録 ${input.capture_manifest_sha256}`,108,7);
 const version=options.rendererVersion??rendererVersion107;
 const manifest={renderer_version:version,capture_id:input.capture_id,capture_manifest:input.capture_manifest,bundle_manifest:input.bundle_manifest,documents:records};
 await out.attach(new TextEncoder().encode(JSON.stringify(manifest,null,2)),'registration-manifest.json',{mimeType:'application/json'});
 await out.attach(base64Bytes107(input.final_png_base64),'original-final-signature.png',{mimeType:'image/png'});
 out.setTitle('SKO 書類確認と署名');out.setProducer(version);out.setCreator('SKO');
 const bytes=await out.save();if(bytes.length>20971520)fail('output_too_large');
 return{bytes,pdf_sha256:await sha107(bytes),renderer_version:version,capture_manifest_sha256:input.capture_manifest_sha256};
}

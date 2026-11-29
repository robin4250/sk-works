import {renderFinalBundle107,base64Bytes107,sha107,RenderDenied107} from '../worker-document-finalize107/renderer.mjs';
export const rendererVersion110='sko-trusted-role-render110-v1';
const fail=s=>{throw new RenderDenied107(s);};
export function imageDimensions110(bytes,mime){
 let width,height;
 if(mime==='image/png'){
  if(bytes.length<33||Array.from(bytes.subarray(0,8)).join(',')!=='137,80,78,71,13,10,26,10'||String.fromCharCode(...bytes.subarray(12,16))!=='IHDR')fail('identity_image_unreadable');
  const v=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);if(v.getUint32(8)!==13)fail('identity_image_unreadable');width=v.getUint32(16);height=v.getUint32(20);
 }else if(mime==='image/jpeg'){
  if(bytes.length<4||bytes[0]!==255||bytes[1]!==216)fail('identity_image_unreadable');let at=2,count=0;
  while(at<bytes.length&&++count<2048){
   if(bytes[at++]!==255)fail('identity_image_unreadable');while(bytes[at]===255)at++;const marker=bytes[at++];
   if(marker===217||marker===218)break;if(marker===1||marker===216)continue;
   if(at+2>bytes.length)fail('identity_image_unreadable');const length=(bytes[at]<<8)|bytes[at+1];if(length<2||at+length>bytes.length)fail('identity_image_unreadable');
   if([192,193,194,195,197,198,199,201,202,203,205,206,207].includes(marker)){if(length<8)fail('identity_image_unreadable');height=(bytes[at+3]<<8)|bytes[at+4];width=(bytes[at+5]<<8)|bytes[at+6];break;}at+=length;
  }
 }
 if(!Number.isInteger(width)||!Number.isInteger(height)||width<1||height<1||width>4096||height>4096||width*height>4194304)fail('identity_image_geometry');
 return{width,height};
}
export async function renderRole110(input,PDFDocument,fontkit,font){
 const role=input?.capture_manifest?.signer_role;
 if(!['guarantor','guardian','company'].includes(role)||input.invitation_manifest?.signer_role!==role)fail('independent_role_invalid');
 const source=structuredClone(input.source_document);
 if(!source||!source.field_policy?.signer_roles?.includes(role))fail('independent_role_not_required');
 if(input.capture_manifest.version_manifest_sha256!==source.manifest_sha256)fail('independent_role_source_mismatch');
 let identity_decoded=false;
 if(input.identity_base64!=null){
  const bytes=base64Bytes107(input.identity_base64);
  if(bytes.length<50||bytes.length>8388608||await sha107(bytes)!==input.identity_sha256)fail('identity_hash_mismatch');
  if(input.identity_mime==='application/pdf'){
   let pdf;try{pdf=await PDFDocument.load(bytes,{ignoreEncryption:false,updateMetadata:false,throwOnInvalidObject:true});}catch{fail('identity_pdf_unreadable');}
   if(pdf.getPageCount()<1||pdf.getPageCount()>4)fail('identity_pdf_pages');
   for(const p of pdf.getPages()){const s=p.getSize();if(s.width<1||s.height<1||s.width>2000||s.height>2000)fail('identity_pdf_geometry');}
  }else if(['image/png','image/jpeg'].includes(input.identity_mime)){
   const geometry=imageDimensions110(bytes,input.identity_mime);
   try{const pdf=await PDFDocument.create();const image=input.identity_mime==='image/png'?await pdf.embedPng(bytes):await pdf.embedJpg(bytes);
    if(image.width!==geometry.width||image.height!==geometry.height||image.width<1||image.height<1||image.width>4096||image.height>4096||image.width*image.height>4194304)fail('identity_image_geometry');
   }catch(e){if(e instanceof RenderDenied107)throw e;fail('identity_image_unreadable');}
  }else fail('identity_type_invalid');
  identity_decoded=true;
 }
 if(input.capture_manifest.identity_required===true&&!identity_decoded)fail('identity_required');
 // Only exact immutable reserved markers for this independent signer are filled.
 // These values come from the captured actual signer's declaration, never from
 // the employee profile or tablet-supplied PDF/layout.
 const identity=input.capture_manifest.declared_identity??{};
 for(const e of source.layout){
  const match=new RegExp(`^${role}[.](name|address|phone|relationship)$`).exec(e.field??'');
  if(match){const value=identity[match[1]]??'';if(typeof value!=='string')fail('identity_invalid');
   source.values[e.id]=value;source.field_policy.fields.push({key:e.id,owner:'company',kind:'text',required:false,company_value:value});}
 }
 const wrapped={capture_id:input.capture_id,capture_manifest:input.capture_manifest,capture_manifest_sha256:input.capture_manifest_sha256,
  bundle_manifest:input.invitation_manifest,documents:[source],final_strokes:input.strokes,final_png_base64:input.png_base64};
 const result=await renderFinalBundle107(wrapped,PDFDocument,fontkit,font,{role,rendererVersion:rendererVersion110});
 // ID originals remain in the private capture record. They are deliberately
 // absent from the PDF and its attachments shown to the employee.
 return{...result,identity_decoded,identity_sha256:identity_decoded?input.identity_sha256:null};
}

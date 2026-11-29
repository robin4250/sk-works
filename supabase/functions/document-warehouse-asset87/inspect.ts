type PdfParser={load(bytes:Uint8Array,options:Record<string,unknown>):Promise<any>;create():Promise<any>};
export async function inspectAsset(bytes:Uint8Array,mime:string,PDFDocument:PdfParser):Promise<unknown>{
  if(mime==='application/pdf'){
   if(new TextDecoder().decode(bytes.subarray(0,5))!=='%PDF-')throw Error('pdf');const d=await PDFDocument.load(bytes,{ignoreEncryption:false,updateMetadata:false,throwOnInvalidObject:true});if(d.getPageCount()<1||d.getPageCount()>100)throw Error('pages');return d.getPages().map((p,i)=>{const {width,height}=p.getSize(),rotation=((p.getRotation().angle%360)+360)%360;if(width<1||height<1||width>20000||height>20000||![0,90,180,270].includes(rotation))throw Error('geometry');return{page:i+1,width,height,rotation};});
  }
  const d=await PDFDocument.create();const image=mime==='image/png'?await d.embedPng(bytes):await d.embedJpg(bytes);if(image.width<1||image.height<1||image.width>4096||image.height>4096||image.width*image.height>4194304)throw Error('image');return null;
}

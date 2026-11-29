import {PDFDocument} from 'npm:pdf-lib@1.17.1';
import {inspectAsset} from './inspect.ts';
import {createBackend} from './backend.ts';
import {createHandler} from './handler.ts';
const url=Deno.env.get('SUPABASE_URL')!,anon=Deno.env.get('SUPABASE_ANON_KEY')!,service=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
Deno.serve(createHandler(createBackend(url,anon,service,(bytes,mime)=>inspectAsset(bytes,mime,PDFDocument))));

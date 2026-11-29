import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'company_logo_image113.dart';
import '../data/supabase_backend.dart';
import '../features/settings/company_seal_style_repository.dart';
import '../international/language_controller.dart';
import 'company_logo113.dart';
import 'company_logo_seed113.dart';

class CompanyLogoSettings113 extends StatefulWidget {
 const CompanyLogoSettings113({super.key});
 @override
 State<CompanyLogoSettings113> createState()=>_CompanyLogoSettings113State();
}
class _CompanyLogoSettings113State extends State<CompanyLogoSettings113> {
 CompanyLogoEntry113? _entry;
 Uint8List? _bytes;
 bool _enabled=false, _busy=true;
 String? _error;
 String t(String ja,String en)=>SkoLanguageController.isEnglish?en:ja;
 @override
 void initState(){super.initState();_load();}
 Future<void> _load() async {
  try {
   final repository=CompanySealStyleRepository.maybeCreate();
   if(repository==null) throw StateError('Authentication required');
   final context=await repository.loadContext();
   await CompanyLogo113.ensureLoaded(refresh:true);
   final entry=CompanyLogo113.entries.singleWhere((e)=>e.companyId==context.companyId);
   if(!mounted)return;
   setState((){_entry=entry;_bytes=entry.bytes;_enabled=entry.enabled;_busy=false;_error=null;});
  } catch(e){if(mounted)setState((){_busy=false;_error=t('会社ロゴを取得できませんでした。再読み込みしてください。','Could not load the company logo. Please retry.');});}
 }
 Future<void> _pick() async {
  final file=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:512,maxHeight:512);
  if(file==null)return;
  if(await file.length()>10*1024*1024){if(mounted)setState(()=>_error=t('10MB以下の画像を選択してください。','Select an image smaller than 10 MB.'));return;}
  try{_setImage(await file.readAsBytes());}catch(_){if(mounted)setState(()=>_error=t('この画像は使用できません。','This image could not be used.'));}
 }
 void _setImage(Uint8List bytes,{bool seed=false}) {
  final encoded=CompanyLogoImage113.normalize(bytes,suppliedSk:seed);
  if(mounted)setState((){_bytes=encoded;_enabled=true;_error=null;});
 }
 Future<void> _save() async {
  final entry=_entry;if(entry==null)return;
  setState(()=>_busy=true);
  try{
   final result=await SupabaseBackend.client.rpc('save_company_logo113',params:{
    'p_company_id':entry.companyId,'p_enabled':_enabled,
    'p_image_base64':_bytes==null?null:base64Encode(_bytes!), 'p_expected_revision':entry.revision});
   if(result is! Map || result['company_id']!=entry.companyId || result['revision']!=entry.revision+1)throw StateError('Unexpected save result');
   await _load();
   if(mounted && _error==null)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('会社ロゴを保存しました。','Company logo saved.'))));
  }catch(_){if(mounted)setState((){_busy=false;_error=t('保存できませんでした。再読み込みしてからお試しください。','Could not save. Reload before trying again.');});}
 }
 @override
 Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:Text(t('会社ロゴ','Company logo')),actions:[IconButton(onPressed:_busy?null:_load,icon:const Icon(Icons.refresh))]),
  body:ListView(padding:const EdgeInsets.all(20),children:[
   if(_busy)const LinearProgressIndicator(),
   if(_entry!=null)Text(_entry!.name,style:Theme.of(context).textTheme.titleLarge),
   const SizedBox(height:16),
   Text(t('登録したロゴを、全書類とアプリ画面の社名の前に表示します。表示OFFでも登録画像は保持します。発行済みのPDFは変更されません。','Show the registered logo before the company name in documents and app screens. Turning it off keeps the image. Previously issued PDFs remain unchanged.')),
   SwitchListTile(title:Text(t('ロゴを表示','Show logo')),value:_enabled,onChanged:_busy||_bytes==null?null:(v)=>setState(()=>_enabled=v)),
   if(_bytes!=null)Center(child:Image.memory(_bytes!,width:96,height:96,fit:BoxFit.contain)),
   const SizedBox(height:16),
   OutlinedButton.icon(onPressed:_busy||_entry==null?null:_pick,icon:const Icon(Icons.image_outlined),label:Text(t('画像を登録・変更','Upload / replace image'))),
   if(_entry?.name=='すみだ建設株式会社')TextButton(onPressed:_busy?null:()=>_setImage(CompanyLogoSeed113.bytes,seed:true),child:Text(t('いただいたSKロゴを使用','Use supplied SK logo'))),
   const SizedBox(height:16),
   if(_bytes!=null)Center(child:Row(mainAxisSize:MainAxisSize.min,children:[if(_enabled)...[Image.memory(_bytes!,width:18,height:18,fit:BoxFit.contain),const SizedBox(width:4)],Text(_entry?.name??'',style:const TextStyle(fontSize:18))])),
   if(_error!=null)Padding(padding:const EdgeInsets.all(12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
   FilledButton(onPressed:_busy||_entry==null?null:_save,child:Text(t('保存','Save'))),
  ]));
}

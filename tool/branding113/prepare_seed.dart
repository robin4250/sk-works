import 'dart:io';
import 'dart:convert';
import 'package:sk_works/branding/company_logo_seed113.dart';
import 'package:sk_works/branding/company_logo_image113.dart';

void main() {
  final bytes = CompanyLogoImage113.normalize(
    CompanyLogoSeed113.bytes,
    suppliedSk: true,
  );
  File('../branding113-logo.png').writeAsBytesSync(bytes);
  File('../branding113-seed.sql').writeAsStringSync('''do \$\$
 declare cid uuid;
 begin
 if (select count(*) from public.companies where name='すみだ建設株式会社') <> 1 then
 raise exception 'Exact company required'; end if;
 select id into cid from public.companies where name='すみだ建設株式会社';
 insert into private.company_logos113(company_id,enabled,image_base64,revision)
 values(cid,true,'${base64Encode(bytes)}',1) on conflict(company_id) do nothing;
 end\$\$;
''');
  stdout.writeln(
    'Prepared normalized 128px corporate logo (${bytes.length} bytes).',
  );
}

import 'dart:typed_data';
import 'package:image/image.dart' as img;

class CompanyLogoImage113 {
 static Uint8List normalize(Uint8List bytes,{bool suppliedSk=false}) {
  var decoded=img.decodeImage(bytes);
  if(decoded==null)throw StateError('Invalid company image');
  if(suppliedSk)decoded=img.copyCrop(decoded,x:19,y:19,width:184,height:184);
  final small=img.copyResize(decoded,width:decoded.width>=decoded.height?128:null,height:decoded.height>decoded.width?128:null);
  final encoded=Uint8List.fromList(img.encodePng(small));
  if(encoded.length>135000)throw StateError('Company image too large');
  return encoded;
 }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/main.dart';
import 'package:sk_works/widgets/sko_scroll_chrome.dart';

void main() {
  testWidgets('hidden chrome retains geometry and element but cannot receive taps', (tester) async {
    final visible=ValueNotifier(true);
    addTearDown(visible.dispose);
    var taps=0;
    final child=SizedBox(height:64, child:TextButton(onPressed:()=>taps++,child:const Text('Navigation test')));
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:ValueListenableBuilder<bool>(valueListenable:visible,builder:(_,v,_)=>SkoStableScrollChrome(visible:v,child:child)))));
    final finder=find.text('Navigation test');
    final element=tester.element(finder); final rect=tester.getRect(finder);
    visible.value=false; await tester.pump();
    expect(tester.element(finder),same(element));expect(tester.getRect(finder),rect);expect(finder.hitTestable(),findsNothing);
    await tester.tapAt(rect.center);await tester.pump();expect(taps,0);
    visible.value=true;await tester.pump();await tester.tap(finder);expect(taps,1);
  });
  testWidgets('home header and footer preserve mounted geometry on both visibility changes', (tester) async {
    SharedPreferences.setMockInitialValues({});SkoScrollChromeController.visible.value=true;
    addTearDown(()=>SkoScrollChromeController.visible.value=true);
    await tester.binding.setSurfaceSize(const Size(360,800));addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const SkWorksApp(allowLocalFallback:true));await tester.pumpAndSettle();
    final nav=find.byType(NavigationBar);final element=tester.element(nav);final rect=tester.getRect(nav);
    for(final value in [false,true,false,true]) {
      SkoScrollChromeController.visible.value=value;await tester.pumpAndSettle();
      expect(tester.element(nav),same(element));expect(tester.getRect(nav),rect);
      expect(nav.hitTestable(),value?findsOneWidget:findsNothing);
    }
    expect(tester.takeException(),isNull);
  });
}

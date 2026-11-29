import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_portrait_repository.dart';
import 'package:sk_works/features/people/employee_portrait_registration_page.dart';
import 'package:sk_works/features/people/people_cloud_repository.dart';
import 'package:sk_works/features/people/worker_document_repository.dart';
import 'package:sk_works/features/people/worker_document_photos.dart';
import 'package:sk_works/features/people/worker_document_photo_editor.dart';
import 'worker_document_managed_save_http_test.dart' as managed;
import 'package:sk_works/features/auth/app_auth_mutation_gateway.dart';
import 'package:sk_works/features/auth/app_auth_logout_persistence.dart';

class _NativeFixtureHttp extends HttpOverrides {}

class _Documents extends WorkerDocumentRepository {
 _Documents(this.fixture):super.forTesting(fixture.client);
 final managed.Fixture fixture;
 bool missing=false,inactive=false,foreign=false;Object? loadError;
 Completer<void>? readHold,readEntered;
 @override Future<Map<String,List<Map<String,dynamic>>>> loadAll({bool includeHiddenRequirements=false}) async {
  final error=loadError;if(error!=null)throw error;
  final hold=readHold;if(hold!=null){if(readEntered?.isCompleted==false){readEntered!.complete();}await hold.future;}
  return {
  'workers':[if(!inactive){'id':managed.worker,'status':'active'}],
  'requirements':[if(!missing){'id':managed.requirement,'company_id':foreign?'foreign':managed.company,'name':'顔写真','scope':'internal','is_active':true,'sort_order':0}],
  'statuses':[if((fixture.saved??fixture.existing) case final row?) {...row,'worker_id':managed.worker,'requirement_id':managed.requirement}],
 };
 }
}
class _HeldLogout implements AppLogoutPersistenceFence {
 final intent=Completer<void>();
 @override bool get blocked=>false;
 @override Future<void> persistIntent()=>intent.future;
 @override Future<void> confirmLocalRemoval() async {}
 @override Future<void> releaseFence(bool Function() localLogoutStillConfirmed) async {}
}
Future<void> drainPortraitIo(WidgetTester tester) async {
 // Finish outer route entry before testing whether its IO spinner exists.
 // Otherwise an offstage first frame can skip the real-IO drain entirely.
 await tester.pump(const Duration(milliseconds:350));
 final clock=Stopwatch()..start();
 while(find.byType(LinearProgressIndicator).evaluate().isNotEmpty){
  if(clock.elapsed>const Duration(seconds:5)){throw StateError('portrait fixture IO did not settle');}
  await tester.runAsync(() async {await Future<void>.delayed(const Duration(milliseconds:5));});
  // Saving can pop the route while its progress indicator is still mounted.
  await tester.pump(const Duration(milliseconds: 16));
 }
 await tester.pumpAndSettle();
}
Future<void> cleanupPortraitIo(WidgetTester tester,Future<void> Function() cleanup) async {
 var done=false;Object? failure;
 await tester.runAsync(() async {
  unawaited(cleanup().then((_) {done=true;},onError:(Object error){failure=error;done=true;}));
 });
 final clock=Stopwatch()..start();
 while(!done){
  if(clock.elapsed>const Duration(seconds:5)){throw StateError('portrait fixture cleanup did not settle');}
  await tester.runAsync(() async {await Future<void>.delayed(const Duration(milliseconds:5));});
  await tester.pump(Duration.zero);
 }
 if(failure!=null){throw failure!;}
}
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 late managed.Fixture f;late PersonnelPrivacySession session;late _Documents docs;late EmployeePortraitRepository repo;int privacyReads=0;bool fixtureClosed=false;
 setUp(() async {
  privacyReads=0;fixtureClosed=false;f=managed.Fixture();
  await HttpOverrides.runZoned(f.start,createHttpClient:(context)=>_NativeFixtureHttp().createHttpClient(context));docs=_Documents(f);
  session=PersonnelPrivacySession(actor:managed.actor,company:managed.company,currentActor:()=>f.client.auth.currentUser?.id,
    load:() async {privacyReads++;return PersonnelPrivacySnapshot(actor:managed.actor,company:managed.company,role:f.role,canManage:f.role!='viewer',records:[{'id':managed.worker}]);});
  repo=EmployeePortraitRepository.forTesting(privacySession:session,workerId:managed.worker,client:f.client,documents:docs);
 });
 Future<void> closeFixture() async {
  if(fixtureClosed){return;}fixtureClosed=true;
  try{await repo.dispose();}finally{session.dispose();await f.close();}
 }
 tearDown(closeFixture);
 WorkerDocumentPhoto photo()=>WorkerDocumentPhoto.pending(base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='),'portrait.png');
 test('actual managed HTTP upload then row binding retains originals and resets new-photo verification',() async {
  f.existing={'id':managed.statusId,'updated_at':'2026-10-11T00:00:00Z','attachment_path':managed.savedPath,'attachment_paths':[managed.savedPath],'status':'verified','original_verified':true,'notes':'keep'};
  final draft=await repo.load();await repo.save(draft,photo());
  expect(f.saved!['worker_id'],managed.worker);expect(f.saved!['requirement_id'],managed.requirement);
  expect(f.saved!['status'],'submitted');expect(f.saved!['original_verified'],false);expect(f.saved!['notes'],'keep');
  expect((f.saved!['attachment_paths'] as List).last,managed.savedPath);
  expect(f.requests.where((r)=>r.method=='DELETE'),isEmpty);
  final patch=f.requests.singleWhere((r)=>r.method=='PATCH');
  expect(patch.uri.queryParameters['updated_at'],'eq.2026-10-11T00:00:00Z');
 });
 for(final scenario in ['missing','inactive','foreign','viewer','storage denied','stale']){
  test('$scenario refuses without deleting originals or reporting success',() async {
   if(scenario=='missing'){docs.missing=true;}
   if(scenario=='inactive'){docs.inactive=true;}
   if(scenario=='foreign'){docs.foreign=true;}
   if(scenario=='viewer'){f.role='viewer';}
   if(scenario=='storage denied'){f.uploadDenied=true;}
   if(['missing','inactive','foreign','viewer'].contains(scenario)){
    await expectLater(repo.load(),throwsA(anything));expect(f.mutations,isEmpty);return;
   }
   final draft=await repo.load();
   if(scenario=='stale')f.existing={'id':managed.statusId,'updated_at':'2026-10-20T00:00:00Z'};
   await expectLater(repo.save(draft,photo()),throwsA(anything));expect(f.saved,isNull);
   expect(f.requests.where((r)=>r.method=='DELETE'),isEmpty);
   if(scenario=='storage denied'){expect(f.requests.where((r)=>r.uri.path.endsWith('/worker_document_statuses')&&r.method!='GET'),isEmpty);}
  });
 }
 test('Auth switch during actual upload prevents metadata write via additive scope hook',() async {
  final draft=await repo.load();f.switchActor=true;
  await expectLater(repo.save(draft,photo()),throwsA(anything));expect(f.saved,isNull);
  expect(f.requests.where((r)=>r.uri.path.endsWith('/worker_document_statuses')&&r.method!='GET'),isEmpty);
 });
 test('fresh same-UID sign-in invalidates captured portrait owner before any upload',() async {
  final draft=await repo.load();
  await f.client.auth.signInWithPassword(email:'fixture@example.test',password:'fixture');
  await Future<void>.delayed(Duration.zero);
  expect(f.client.auth.currentUser?.id,managed.actor);
  await expectLater(repo.save(draft,photo()),throwsA(anything));expect(f.mutations,isEmpty);
 });
 test('additive scope callback refuses metadata after upload even when UID is unchanged',() async {
  var refused=false;
  await expectLater(WorkerDocumentRepository.forTesting(f.client).saveManagedDocumentPhotos(
    workerId:managed.worker,requirementId:managed.requirement,status:'submitted',originalVerified:false,notes:'',photos:[photo()],expectedRow:null,
    requireScope:(){if(f.requests.any((r)=>r.uri.path.startsWith('/storage/v1/object/'))){refused=true;throw const PersonnelScopeChanged();}}),throwsA(anything));
  expect(refused,true);expect(f.client.auth.currentUser?.id,managed.actor);expect(f.saved,isNull);
 });
 test('logout intent blocks portrait save before SDK session removal',() async {
  final draft=await repo.load();final held=_HeldLogout();
  final gateway=AppAuthMutationGateway.bindPersistence(f.client,held);
  final logout=gateway.signOut();
  expect(gateway.logoutQuarantine.state,AppLogoutQuarantineState.pending);
  expect(f.client.auth.currentUser?.id,managed.actor);
  await expectLater(repo.save(draft,photo()),throwsA(anything));expect(f.mutations,isEmpty);
  held.intent.complete();await logout;
 });
 test('new authorization cannot revive old upload after privacy epoch changes',() async {
  final draft=await repo.load();docs.readHold=Completer<void>();docs.readEntered=Completer<void>();
  final old=repo.save(draft,photo());final oldRejected=expectLater(old,throwsA(anything));
  await docs.readEntered!.future;
  session.didChangeAppLifecycleState(AppLifecycleState.paused);
  session.didChangeAppLifecycleState(AppLifecycleState.resumed);
  await session.read();
  final newer=repo.load();final newRejected=expectLater(newer,throwsA(anything));
  docs.readHold!.complete();await newRejected;await oldRejected;
  expect(f.mutations,isEmpty);
 });
 test('dispose during admission cannot start a new personnel read',() async {
  final pending=repo.load();final rejected=expectLater(pending,throwsA(isA<PersonnelScopeChanged>()));
  await repo.dispose();await rejected;expect(privacyReads,0);expect(f.mutations,isEmpty);
 });
 test('invalid PDF, empty and oversized input cannot call Storage',() async {
  final draft=await repo.load();
  for(final input in [WorkerDocumentPhoto.pending(Uint8List.fromList(utf8.encode('%PDF-1.7')),'photo.pdf'),WorkerDocumentPhoto.pending(Uint8List(0),'empty.jpg'),WorkerDocumentPhoto.pending(Uint8List(6*1024*1024+1),'large.jpg')]){
   await expectLater(repo.save(draft,input),throwsA(anything));
  }
  expect(f.mutations,isEmpty);
 });
 testWidgets('photo page requires explicit selection/save; cancellation never uploads',(tester) async {
  try {
   await tester.pumpWidget(MaterialApp(home:EmployeePortraitRegistrationPage(privacySession:session,workerId:managed.worker,companyName:'テスト会社',repositoryOverride:repo,photoPicker:(_)async=>[photo()])));
   await drainPortraitIo(tester);
   final save=find.byKey(const Key('employee-portrait-save'));expect(tester.widget<FilledButton>(save).onPressed,isNull);
   await tester.tap(find.byKey(const Key('employee-portrait-pick')));await tester.pump();await drainPortraitIo(tester);
   expect(tester.widget<FilledButton>(save).onPressed,isNotNull);expect(f.mutations,isEmpty);
   await tester.tap(find.text('キャンセル'));await tester.pump();
   expect(f.mutations,isEmpty);
  } finally {
   await cleanupPortraitIo(tester,closeFixture);
   await tester.pumpWidget(const SizedBox());
  }
 },timeout:const Timeout(Duration(seconds:30)));
 for(final revoke in [false,true]){
  testWidgets('actual private photo editor disappears on ${revoke?'revocation':'background'} without upload or resurrection',(tester) async {
   try {
    await tester.pumpWidget(MaterialApp(home:EmployeePortraitRegistrationPage(privacySession:session,workerId:managed.worker,companyName:'テスト会社',repositoryOverride:repo,
      photoPicker:(innerContext)=>editWorkerDocumentPhotos(innerContext,paths:const [],useRootNavigator:false,initialPhotos:[photo()],signedUrl:(_)=>throw StateError('not a saved fixture')))));
    await drainPortraitIo(tester);
    await tester.tap(find.byKey(const Key('employee-portrait-pick')));await tester.pump();await tester.pump(const Duration(milliseconds:250));
    expect(find.text('写真を確定'),findsOneWidget);expect(find.byType(Image),findsOneWidget);
    if(revoke){session.revoke();}else{session.didChangeAppLifecycleState(AppLifecycleState.paused);}
    await tester.pump();await tester.pump(const Duration(milliseconds:250));
    expect(find.text('写真を確定'),findsNothing);expect(find.byType(Image),findsNothing);expect(find.text('写真を確定'),findsNothing);
    if(!revoke){session.didChangeAppLifecycleState(AppLifecycleState.resumed);await tester.runAsync(session.refresh);await tester.pump();}
    expect(find.byType(Image),findsNothing);expect(find.text('写真を確定'),findsNothing);expect(f.mutations,isEmpty);
   } finally {await cleanupPortraitIo(tester,closeFixture);await tester.pumpWidget(const SizedBox());}
  },timeout:const Timeout(Duration(seconds:30)));
 }
 for(final save in [false,true]){
  testWidgets('private Navigator returns ${save?'saved true':'cancel false'} to the outer route',(tester) async {
   bool? result;
   try {
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(outerContext)=>FilledButton(onPressed:() async {
      result=await Navigator.of(outerContext).push<bool>(MaterialPageRoute(builder:(_)=>EmployeePortraitRegistrationPage(
        privacySession:session,workerId:managed.worker,companyName:'テスト会社',repositoryOverride:repo,photoPicker:(_)async=>[photo()])));
    },child:const Text('外側の社員画面')))));
    await tester.tap(find.text('外側の社員画面'));await tester.pump();await drainPortraitIo(tester);
    if(save){
      await tester.tap(find.byKey(const Key('employee-portrait-pick')));await tester.pump();await drainPortraitIo(tester);
      await tester.tap(find.byKey(const Key('employee-portrait-save')));await tester.pump();await drainPortraitIo(tester);
    }else{await tester.tap(find.text('キャンセル'));await tester.pumpAndSettle();}
    expect(result,save);expect(find.text('外側の社員画面'),findsOneWidget);expect(find.byKey(const Key('employee-portrait-save')),findsNothing);
    expect(f.saved!=null,save);
   } finally {await cleanupPortraitIo(tester,closeFixture);await tester.pumpWidget(const SizedBox());}
  },timeout:const Timeout(Duration(seconds:30)));
 }
 testWidgets('missing face requirement offers existing explicit settings entry without creating rows',(tester) async {
  docs.missing=true;
  try {
   await tester.pumpWidget(MaterialApp(home:EmployeePortraitRegistrationPage(privacySession:session,workerId:managed.worker,companyName:'テスト会社',repositoryOverride:repo)));
   await drainPortraitIo(tester);
   expect(find.byKey(const Key('employee-portrait-settings')),findsOneWidget);expect(f.mutations,isEmpty);
  } finally {
   await cleanupPortraitIo(tester,closeFixture);
   await tester.pumpWidget(const SizedBox());
  }
 },timeout:const Timeout(Duration(seconds:30)));
 testWidgets('initial read failure is not reported as a save and never uploads',(tester) async {
  docs.loadError=Exception('fixture read failure');
  try {
   await tester.pumpWidget(MaterialApp(home:EmployeePortraitRegistrationPage(privacySession:session,workerId:managed.worker,companyName:'テスト会社',repositoryOverride:repo)));
   await drainPortraitIo(tester);
   expect(find.text('写真の登録情報を読み込めませんでした。画面を開き直して確認してください。'),findsOneWidget);
   expect(find.text('写真を保存できませんでした。元の登録を再読み込みして確認してください。'),findsNothing);
   expect(tester.widget<OutlinedButton>(find.byKey(const Key('employee-portrait-pick'))).onPressed,isNull);
   expect(f.mutations,isEmpty);
  } finally {await cleanupPortraitIo(tester,closeFixture);await tester.pumpWidget(const SizedBox());}
 });
 testWidgets('route refresh polling and real portrait admission share fresh proof',(tester) async {
  await tester.runAsync(repo.dispose);session.dispose();privacyReads=0;bool hold=false;final pending=Completer<PersonnelPrivacySnapshot>();
  PersonnelPrivacySnapshot fresh()=>PersonnelPrivacySnapshot(actor:managed.actor,company:managed.company,role:'owner',canManage:true,records:[{'id':managed.worker}]);
  session=PersonnelPrivacySession(actor:managed.actor,company:managed.company,currentActor:()=>f.client.auth.currentUser?.id,load:(){privacyReads++;return hold?pending.future:Future.value(fresh());});
  repo=EmployeePortraitRepository.forTesting(privacySession:session,workerId:managed.worker,client:f.client,documents:docs);
  await tester.runAsync(session.read);hold=true;
  try {
   await tester.pumpWidget(MaterialApp(home:PersonnelPrivacyView(session:session,builder:(_,__)=>EmployeePortraitRegistrationPage(privacySession:session,workerId:managed.worker,companyName:'テスト会社',repositoryOverride:repo))));
   await tester.pump();unawaited(session.refresh());await tester.pump();expect(privacyReads,2);
   pending.complete(fresh());await drainPortraitIo(tester);
   expect(tester.widget<OutlinedButton>(find.byKey(const Key('employee-portrait-pick'))).onPressed,isNotNull);
   expect(find.text('写真を保存できませんでした。元の登録を再読み込みして確認してください。'),findsNothing);expect(f.mutations,isEmpty);
  } finally {await cleanupPortraitIo(tester,closeFixture);await tester.pumpWidget(const SizedBox());}
 });

 for(final save in [false,true]){
  testWidgets('actual SDK cold restore permits portrait first load and explicit ${save?'save':'selection'}',(tester) async {
   await tester.runAsync(() async {
    await repo.dispose();session.dispose();
    await f.client.auth.setInitialSession(jsonEncode(f.client.auth.currentSession!.toJson()));
    final initial=f.client.auth.currentSession!;
    await f.client.auth.recoverSession(jsonEncode(initial.toJson()));
    final captured=f.client.auth.currentSession!;
    final cached=await f.client.auth.onAuthStateChange.first;
    expect(identical(cached.session,initial),isTrue);
    expect(identical(initial,captured),isFalse);
    expect(jsonEncode(initial.toJson()),jsonEncode(captured.toJson()));
    session=PersonnelPrivacySession(actor:managed.actor,company:managed.company,currentActor:()=>f.client.auth.currentUser?.id,currentSessionToken:()=>f.client.auth.currentSession?.accessToken,
     load:()async=>PersonnelPrivacySnapshot(actor:managed.actor,company:managed.company,role:f.role,canManage:f.role!='viewer',records:[{'id':managed.worker}]));
    repo=EmployeePortraitRepository.forTesting(privacySession:session,workerId:managed.worker,client:f.client,documents:docs);
   });
   try {
    await tester.pumpWidget(MaterialApp(home:EmployeePortraitRegistrationPage(privacySession:session,workerId:managed.worker,companyName:'テスト会社',repositoryOverride:repo,photoPicker:(_)async=>[photo()])));
    await drainPortraitIo(tester);
    expect(tester.widget<OutlinedButton>(find.byKey(const Key('employee-portrait-pick'))).onPressed,isNotNull);
    expect(f.mutations,isEmpty);
    await tester.tap(find.byKey(const Key('employee-portrait-pick')));await tester.pump();await drainPortraitIo(tester);
    expect(tester.widget<FilledButton>(find.byKey(const Key('employee-portrait-save'))).onPressed,isNotNull);expect(f.mutations,isEmpty);
    if(save){await tester.tap(find.byKey(const Key('employee-portrait-save')));await tester.pump();await drainPortraitIo(tester);expect(f.saved,isNotNull);}
   } finally {await cleanupPortraitIo(tester,closeFixture);await tester.pumpWidget(const SizedBox());}
  },timeout:const Timeout(Duration(seconds:30)));
 }

}

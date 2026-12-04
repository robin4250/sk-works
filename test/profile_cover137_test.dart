import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:sk_works/features/profile/profile_cover_image137.dart';
import 'package:sk_works/features/profile/profile_cover_repository137.dart';
import 'package:sk_works/features/profile/profile_header137.dart';
import 'package:sk_works/features/profile/profile_content_layout137.dart';
import 'app_auth_mutation_gateway_test.dart' as fixture;

Uint8List photo() => img.encodeJpg(img.Image(width: 120, height: 80));
Future<void> seedCover(fixture.Wire wire, {String uid = fixture.actor}) async {
  final session = fixture.session(uid: uid);
  final parts = (session['access_token'] as String).split('.');
  final claims =
      jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
          as Map<String, dynamic>;
  claims['role'] = 'authenticated';
  parts[1] = base64Url
      .encode(utf8.encode(jsonEncode(claims)))
      .replaceAll('=', '');
  session['access_token'] = parts.join('.');
  await wire.client.auth.setInitialSession(jsonEncode(session));
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test('cover is a metadata-free JPEG within 960px and 96KiB', () {
    final image = img.Image(width: 1600, height: 1200);
    image.exif.imageIfd.make = 'PRIVATE_SOURCE_METADATA';
    for (final pixel in image) {
      pixel.setRgb(
        (pixel.x * 37 + pixel.y * 23) % 256,
        (pixel.x * 11 + pixel.y * 97) % 256,
        (pixel.x * 47 + pixel.y * 19) % 256,
      );
    }
    final bytes = encodeProfileCover137(img.encodeJpg(image, quality: 90));
    final output = img.decodeJpg(bytes)!;
    expect(bytes.length, lessThanOrEqualTo(96 * 1024));
    expect(output.width, lessThanOrEqualTo(960));
    expect(output.width / output.height, closeTo(3.2, .05));
    expect(
      utf8.decode(bytes, allowMalformed: true),
      isNot(contains('PRIVATE_SOURCE_METADATA')),
    );
  });
  test('invalid and oversized originals are rejected', () {
    expect(() => encodeProfileCover137(Uint8List(0)), throwsFormatException);
    expect(
      () => encodeProfileCover137(Uint8List(12 * 1024 * 1024 + 1)),
      throwsFormatException,
    );
    expect(
      () => encodeProfileCover137(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });
  group('existing private storage and actor scope', () {
    late fixture.Wire wire;
    setUp(() {
      wire = fixture.Wire();
    });
    tearDown(() async => wire.client.dispose());
    test('absent cover reads only the current owner folder', () async {
      await seedCover(wire);
      wire.respond = (request) async {
        expect(request.url.path, '/storage/v1/object/list/profile-photos');
        expect(jsonDecode(request.body)['prefix'], '${fixture.actor}/cover');
        return fixture.Wire.json([]);
      };
      expect(await ProfileCoverRepository137(wire.client).load(), isNull);
      expect(wire.calls, hasLength(1));
    });
    test(
      'saving sends only small JPEG bytes into the actor cover path',
      () async {
        await seedCover(wire);
        final jpeg = photo();
        wire.respond = (request) async {
          expect(
            request.url.path,
            '/storage/v1/object/profile-photos/${fixture.actor}/cover/background137.jpg',
          );
          expect(request.headers['x-upsert'], 'true');
          final start = request.bodyBytes.indexOf(255);
          expect(start, greaterThanOrEqualTo(0));
          expect(
            request.bodyBytes.skip(start).take(jpeg.length).toList(),
            jpeg,
          );
          expect(request.bodyBytes.length, lessThan(jpeg.length + 2048));
          return fixture.Wire.json({
            'Key': 'profile-photos/${fixture.actor}/cover/background137.jpg',
          });
        };
        await ProfileCoverRepository137(wire.client).save(jpeg);
        expect(wire.calls, hasLength(1));
      },
    );
    test(
      'account switch during metadata read prevents downloading prior owner photo',
      () async {
        await seedCover(wire);
        final reply = Completer<http.Response>();
        wire.respond = (_) => reply.future;
        final pending = ProfileCoverRepository137(wire.client).load();
        final rejected = expectLater(pending, throwsA(isA<StateError>()));
        await wire.sent(1);
        await seedCover(wire, uid: fixture.other);
        reply.complete(
          fixture.Wire.json([
            {'name': 'background137.jpg'},
          ]),
        );
        await rejected;
        expect(wire.calls, hasLength(1));
      },
    );
    test('unsigned session cannot read or write a background', () async {
      final repo = ProfileCoverRepository137(wire.client);
      await expectLater(repo.load(), throwsStateError);
      await expectLater(repo.save(photo()), throwsStateError);
      expect(wire.calls, isEmpty);
    });
  });
  for (final width in [320.0, 768.0, 1440.0]) {
    testWidgets('cover and avatar controls fit at width $width', (t) async {
      await t.binding.setSurfaceSize(Size(width, 700));
      addTearDown(() => t.binding.setSurfaceSize(null));
      var covers = 0, avatars = 0;
      final image = MemoryImage(photo());
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileContentLayout137(
              children: [
                ProfileHeader137(
                  cover: image,
                  avatar: image,
                  onChangeCover: () => covers++,
                  onChangeAvatar: () => avatars++,
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('背景写真'));
      await t.tap(find.byTooltip('写真を変更'));
      expect(covers, 1);
      expect(avatars, 1);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}

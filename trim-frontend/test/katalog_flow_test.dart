import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trim_pbl306/features/pengurus/presentation/katalog_pengurus_screen.dart';
import 'package:trim_pbl306/features/warga/presentation/katalog_harga_screen.dart';

const _item = {
  'id': 12,
  'nama_sampah': 'Botol Uji',
  'kelompok': 'LOGAM',
  'harga': 'Rp 4.501/kg',
  'harga_per_kg': 4500.75,
  'deskripsi': 'Pisahkan tutup',
};

http.Response _json(Object data) => http.Response(
  jsonEncode({'data': data}),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  testWidgets('pengurus memakai satu form dengan kelompok tersimpan', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return _json(request.method == 'GET' ? [_item] : _item);
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: KatalogPengurusScreen(showBottomBar: false)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kelola Kategori'), findsNothing);
      final add = find.widgetWithText(FilledButton, 'Tambah Kategori');
      expect(tester.getSize(add).width, 768);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FormField<String>>(
              find.byType(DropdownButtonFormField<String>),
            )
            .initialValue,
        isNull,
      );
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Kategori Baru');
      await tester.enterText(fields.at(1), '4.500');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lainnya').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(requests[1].method, 'POST');
      expect(jsonDecode(requests[1].body), containsPair('kelompok', 'LAINNYA'));
      expect(jsonDecode(requests[1].body), containsPair('harga_per_kg', 4500));

      final edit = find.byTooltip('Edit katalog');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      final dropdown = find.byType(DropdownButtonFormField<String>);
      expect(tester.widget<FormField<String>>(dropdown).initialValue, 'LOGAM');
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kertas & Kardus').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(requests.map((r) => r.url.path), [
        '/api/katalog',
        '/api/katalog',
        '/api/katalog',
        '/api/katalog/12',
        '/api/katalog',
      ]);
      expect(requests[3].method, 'PATCH');
      expect(
        jsonDecode(requests[3].body),
        containsPair('kelompok', 'KERTAS/KARDUS'),
      );
      expect(
        jsonDecode(requests[3].body),
        containsPair('harga_per_kg', 4500.75),
      );
    }, () => client);
  });

  for (final filtered in [false, true]) {
    testWidgets('warga opens photo details (filtered: $filtered)', (
      tester,
    ) async {
      final client = MockClient(
        (_) async => _json([
          {..._item, 'foto_url': '/storage/katalog/botol.jpg'},
          {..._item, 'id': 13, 'nama_sampah': 'Tanpa Foto'},
        ]),
      );
      await http.runWithClient(() async {
        await tester.pumpWidget(const MaterialApp(home: KatalogPage()));
        await tester.pumpAndSettle();
        if (filtered) {
          await tester.tap(find.text('Logam (2)'));
          await tester.pumpAndSettle();
        }
        final photo = find.byTooltip('Lihat foto Botol Uji');
        await tester.ensureVisible(photo);
        await tester.tap(photo);
        await tester.pumpAndSettle();
        final dialog = find.byType(AlertDialog);
        expect(
          find.descendant(of: dialog, matching: find.text('Botol Uji')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: dialog, matching: find.byType(Image)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: dialog, matching: find.text('Pisahkan tutup')),
          findsOneWidget,
        );
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();
        expect(dialog, findsNothing);
        expect(find.byTooltip('Lihat foto Tanpa Foto'), findsNothing);
      }, () => client);
    });
  }
}

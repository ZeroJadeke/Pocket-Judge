import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../data_gen/riftbound_content_preview.dart' as preview;

void main() {
  test('writes an escaped HTML preview from an API response file', () async {
    final directory = await Directory.systemTemp.createTemp();
    try {
      final input = File('${directory.path}/response.json');
      final output = File('${directory.path}/preview.html');
      await input.writeAsString(
        jsonEncode({
          'version': '1.2',
          'sets': [
            {
              'id': 'OGN',
              'name': 'Origins',
              'cards': [
                {
                  'id': 'OGN-001',
                  'name': '<script>alert(1)</script>',
                  'description': 'Text & rules',
                },
              ],
            },
          ],
        }),
      );

      await preview.main([input.path, output.path]);
      final html = await output.readAsString();

      expect(html, contains('Origins'));
      expect(html, contains('&lt;script&gt;alert(1)&lt;/script&gt;'));
      expect(html, contains('Text &amp; rules'));
      expect(html, contains('1 cards shown'));
    } finally {
      await directory.delete(recursive: true);
    }
  });
}

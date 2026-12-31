// `http` comes with supabase_flutter; only its test client is used here.
// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutrilens/features/product/data/datasources/community_product_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> row(String barcode, {String? ingredients}) => {
  'barcode': barcode,
  'product_name': 'Ürün $barcode',
  'ingredients_text': ingredients,
  'nutriments': {'energy_kcal': 100},
  'hp_score': 90,
  'category': 'sut',
};

void main() {
  test('içindekiler listesi olmayan puanlı ürün önerilmez', () async {
    final requests = <Uri>[];
    final client = SupabaseClient(
      'http://localhost',
      'key',
      httpClient: MockClient((request) async {
        requests.add(request.url);
        return http.Response(
          jsonEncode([
            row('1'),
            row('2', ingredients: '  '),
            row('3', ingredients: 'Süt'),
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    final source = CommunityProductSource(client);

    final alternatives = await source.getAlternatives(
      category: 'sut',
      selfBarcode: '9',
      currentHpScore: 50,
    );
    final top = await source.getTopByCategory(category: 'sut');

    expect(alternatives.map((p) => p.barcode), ['3']);
    expect(top.map((p) => p.barcode), ['3']);
    // The server filters too, so such rows do not use up the limit.
    expect(requests, hasLength(2));
    for (final url in requests) {
      expect(url.queryParameters['ingredients_text'], 'neq.');
    }
  });
}

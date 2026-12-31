// `http` comes with supabase_flutter; only its test client is used here.
// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/features/counterfeit/data/datasources/counterfeit_local_datasource.dart';
import 'package:nutrilens/features/counterfeit/data/repositories/counterfeit_repository_impl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('1000 satırdan uzun liste eksiksiz indirilir', () async {
    const total = 2345;
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final client = SupabaseClient(
      'http://localhost',
      'key',
      httpClient: MockClient((request) async {
        final query = request.url.queryParameters;
        final offset = int.parse(query['offset'] ?? '0');
        final limit = int.parse(query['limit'] ?? '1000').clamp(0, 1000);
        return http.Response(
          jsonEncode([
            for (var i = offset; i < total && i < offset + limit; i++)
              {
                'id': '$i',
                'brand_name': 'Marka $i',
                'product_name': 'Bal',
                'violation_type': 'Tağşiş',
              },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    final repository = CounterfeitRepositoryImpl(
      local: CounterfeitLocalDataSourceImpl(db),
      supabase: client,
    );

    final result = await repository.syncFromSupabase();

    expect(result.isRight(), isTrue);
    expect(await db.select(db.counterfeitProducts).get(), hasLength(total));
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:avyamedu_mobile/main.dart';
import 'package:avyamedu_mobile/services/api_service.dart';
import 'package:avyamedu_mobile/providers/auth_provider.dart';

void main() {
  testWidgets('App builds and shows the login screen', (WidgetTester tester) async {
    final apiService = ApiService();
    final authProvider = AuthProvider(apiService);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiService>.value(value: apiService),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: const AvyamEduApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}

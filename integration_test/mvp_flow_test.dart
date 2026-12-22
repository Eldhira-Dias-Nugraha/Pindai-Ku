import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pindaiku/app/app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Alur MVP awal: tampil onboarding atau login tanpa crash', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PindaiKuApp()));
    await tester.pumpAndSettle();

    expect(
      find.text('Scan Cepat, Hasil Jernih').evaluate().isNotEmpty ||
          find.text('PindaiKu').evaluate().isNotEmpty,
      isTrue,
    );
  });
}

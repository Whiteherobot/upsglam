import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upsglam/config/app_config.dart';
import 'package:upsglam/providers/app_providers.dart';

void main() {
  group('normalizar', () {
    test('acepta IP con puerto y quita la barra final', () {
      expect(UrlApiNotifier.normalizar(' http://192.168.1.50:8080/ '), 'http://192.168.1.50:8080');
    });
    test('rechaza lo que no es http(s) o no tiene host', () {
      expect(UrlApiNotifier.normalizar('192.168.1.50:8080'), isNull);
      expect(UrlApiNotifier.normalizar('ftp://servidor'), isNull);
      expect(UrlApiNotifier.normalizar(''), isNull);
    });
  });

  test('la URL se guarda en el teléfono y sobrevive a reiniciar la app', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c1 = ProviderContainer(overrides: [preferenciasProvider.overrideWithValue(prefs)]);
    expect(c1.read(urlApiProvider), AppConfig.apiUrlInicial);
    expect(await c1.read(urlApiProvider.notifier).guardar('http://10.0.0.7:8080'), isTrue);
    c1.dispose();

    final c2 = ProviderContainer(overrides: [preferenciasProvider.overrideWithValue(prefs)]);
    expect(c2.read(urlApiProvider), 'http://10.0.0.7:8080');
    expect(c2.read(dioProvider).options.baseUrl, 'http://10.0.0.7:8080/api');
    c2.dispose();
  });
}

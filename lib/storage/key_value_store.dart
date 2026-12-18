import 'package:shared_preferences/shared_preferences.dart';

/// Armazenamento simples de texto por chave. A leitura é síncrona (os dados
/// são carregados uma vez na abertura do app); a escrita é assíncrona.
abstract interface class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

/// Guarda só na memória. Usado nos testes e como padrão sem persistência.
class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, String>? initial]) : _data = {...?initial};

  final Map<String, String> _data;

  @override
  String? read(String key) => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> remove(String key) async => _data.remove(key);
}

/// Guarda no aparelho: SharedPreferences no Android/iOS, localStorage na web.
class SharedPrefsStore implements KeyValueStore {
  SharedPrefsStore._(this._prefs);

  static Future<SharedPrefsStore> open() async =>
      SharedPrefsStore._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../application/update_check.dart';
import '../domain/update_info.dart';

/// [UpdateFeed] read from a JSON file on the web.
class HttpUpdateFeed implements UpdateFeed {
  HttpUpdateFeed(this._address);

  final Uri _address;

  static const _patience = Duration(seconds: 10);

  @override
  Future<UpdateInfo> latest() async {
    final response = await http.get(_address).timeout(_patience);
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', _address);
    }
    return UpdateInfo.fromJson(jsonDecode(response.body));
  }
}

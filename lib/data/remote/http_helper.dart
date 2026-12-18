import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/app_config.dart';
import 'api_exception.dart';

/// Wraps a request so that low-level failures become [ApiException]s.
/// SocketException / TimeoutException / ClientException => isNetwork = true,
/// which is how the app detects "offline" even when the connectivity
/// plugin reports Wi-Fi (e.g. captive portal, no data).
Future<http.Response> guardedRequest(Future<http.Response> Function() request) async {
  try {
    return await request().timeout(AppConfig.requestTimeout);
  } on SocketException {
    throw const ApiException('No internet connection', isNetwork: true);
  } on TimeoutException {
    throw const ApiException('The server took too long to respond', isNetwork: true);
  } on http.ClientException {
    throw const ApiException('No internet connection', isNetwork: true);
  } on HandshakeException {
    throw const ApiException('Secure connection failed', isNetwork: true);
  }
}

/// Safely decodes a JSON body; throws an [ApiException] on invalid JSON.
dynamic decodeBody(http.Response r) {
  if (r.body.isEmpty) return null;
  try {
    return jsonDecode(r.body);
  } on FormatException {
    throw ApiException('Invalid response from server', statusCode: r.statusCode);
  }
}

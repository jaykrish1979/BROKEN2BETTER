import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../data/defaults.dart';
import '../../../seed/phase1_users.dart';
import '../domain/parsed_receipt.dart';

class AttachmentsApi {
  AttachmentsApi({
    http.Client? client,
    this.baseUrl = kDefaultApiBaseUrl,
    this.user = phase1Jayan,
    this.accessToken,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  String baseUrl;
  Phase1User user;
  String? accessToken;

  Map<String, String> get _headers => {
        'X-User-Id': user.id,
        'Content-Type': 'application/json',
        if (accessToken != null && accessToken!.isNotEmpty) 'Authorization': 'Bearer $accessToken',
      };

  /// Metadata-only: image can stay on-device until a later upload.
  Future<Map<String, dynamic>> createMetadata({
    required String originalFilename,
    required String mimeType,
    required int byteSize,
    String? checksumSha256,
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/attachments'),
      headers: _headers,
      body: jsonEncode({
        'originalFilename': originalFilename,
        'mimeType': mimeType,
        'byteSize': byteSize,
        if (checksumSha256 != null) 'checksumSha256': checksumSha256,
      }),
    );
    _throwIfNotOk(res);
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> uploadFile(File file) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/attachments'))
      ..headers['X-User-Id'] = user.id
      ..files.add(await http.MultipartFile.fromPath('file', file.path));
    final streamed = await _client.send(req);
    final res = await http.Response.fromStream(streamed);
    _throwIfNotOk(res);
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> postOcr({
    required String attachmentId,
    required ParsedReceipt parsed,
    required String engine,
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/attachments/$attachmentId/ocr'),
      headers: _headers,
      body: jsonEncode({
        'engine': engine,
        'rawText': parsed.rawText,
        if (parsed.amount != null) 'parsedAmountInr': parsed.amount!.rupees,
        if (parsed.merchant != null) 'parsedMerchant': parsed.merchant,
        if (parsed.date != null)
          'parsedDate':
              '${parsed.date!.year.toString().padLeft(4, '0')}-${parsed.date!.month.toString().padLeft(2, '0')}-${parsed.date!.day.toString().padLeft(2, '0')}',
        'confidence': parsed.confidence.toJson(),
      }),
    );
    _throwIfNotOk(res);
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> requestCloudOcr(String imagePath) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/ocr/cloud'),
      headers: _headers,
      body: jsonEncode({'note': imagePath}),
    );
    throw HttpException(
      'Cloud OCR not enabled (${res.statusCode}): ${res.body}',
      uri: res.request?.url,
    );
  }

  void _throwIfNotOk(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('API ${res.statusCode}: ${res.body}', uri: res.request?.url);
    }
  }
}

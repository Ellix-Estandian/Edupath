import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class AIExamService {
  static const String _physicalUrl = "http://192.168.1.14:8000";
  static const String _emulatorUrl = "http://10.0.2.2:8000";

  static String? _cachedBaseUrl;

  Future<String> get baseUrl async {
    if (_cachedBaseUrl != null) return _cachedBaseUrl!;

    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      _cachedBaseUrl =
          androidInfo.isPhysicalDevice ? _physicalUrl : _emulatorUrl;
    } else if (Platform.isIOS) {
      final iosInfo = await DeviceInfoPlugin().iosInfo;
      _cachedBaseUrl =
          iosInfo.isPhysicalDevice ? _physicalUrl : "http://127.0.0.1:8000";
    } else {
      _cachedBaseUrl = "http://127.0.0.1:8000";
    }

    return _cachedBaseUrl!;
  }

  Future<String> generateExam({
    required String courseId,
    required String topic,
    required List<Map<String, dynamic>> parts,
  }) async {
    final url = await baseUrl;
    final uri = Uri.parse(
      "$url/generate-exam?"
      "course_id=$courseId"
      "&topic=${Uri.encodeComponent(topic)}"
      "&parts=${Uri.encodeComponent(jsonEncode(parts))}",
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception("Failed to generate examination.");
    }

    final data = jsonDecode(response.body);
    return data["exam"];
  }

  Future<File> downloadExam({
    required String courseId,
    required String topic,
    required List<Map<String, dynamic>> parts,
    String? examTitle,
  }) {
    return _downloadExamFile(
      endpoint: "download-exam",
      fileName: "generated_exam.docx",
      errorMessage: "Unable to download examination.",
      courseId: courseId,
      topic: topic,
      parts: parts,
      examTitle: examTitle,
    );
  }

  Future<File> downloadExamPdf({
    required String courseId,
    required String topic,
    required List<Map<String, dynamic>> parts,
    String? examTitle,
  }) {
    return _downloadExamFile(
      endpoint: "download-exam-pdf",
      fileName: "generated_exam.pdf",
      errorMessage: "Unable to download PDF examination.",
      courseId: courseId,
      topic: topic,
      parts: parts,
      examTitle: examTitle,
    );
  }

  Future<File> _downloadExamFile({
    required String endpoint,
    required String fileName,
    required String errorMessage,
    required String courseId,
    required String topic,
    required List<Map<String, dynamic>> parts,
    String? examTitle,
  }) async {
    final url = await baseUrl;
    final uri = Uri.parse(
      "$url/$endpoint?"
      "course_id=$courseId"
      "&topic=${Uri.encodeComponent(topic)}"
      "&parts=${Uri.encodeComponent(jsonEncode(parts))}"
      "&title=${Uri.encodeComponent(examTitle ?? '')}",
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception(errorMessage);
    }

    final directory = await getApplicationDocumentsDirectory();
    final file = File("${directory.path}/$fileName");
    await file.writeAsBytes(response.bodyBytes);

    return file;
  }

  Future<String> generateLearningObjective({
    required String courseId,
    required String topic,
    String? materialId,
  }) async {
    final url = await baseUrl;
    final uri = Uri.parse(
      '$url/generate-learning-objective?'
      'course_id=$courseId&topic=${Uri.encodeComponent(topic)}'
      '&material_id=${Uri.encodeComponent(materialId ?? '')}',
    );
    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Failed to generate a learning objective.');
    }
    return jsonDecode(response.body)['objective'] as String;
  }
}

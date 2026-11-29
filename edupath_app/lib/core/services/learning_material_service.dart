import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/learning_material.dart';

class LearningMaterialService {
  final supabase = Supabase.instance.client;

  Future<List<LearningMaterial>> getMaterials(String courseId) async {
    final response = await supabase
        .from("learning_materials")
        .select()
        .eq("course_id", courseId)
        .order("created_at");

    print(response.toString());

    final materials = response
        .map<LearningMaterial>(
          (json) => LearningMaterial.fromJson(json),
        )
        .toList();

    if (materials.isEmpty) {
      return [
        LearningMaterial(id: 'demo-$courseId-1', courseId: courseId, fileName: 'Lesson 1: Introduction', filePath: 'demo/lesson-1.pdf', fileType: 'pdf', description: 'An overview of the course foundations.'),
        LearningMaterial(id: 'demo-$courseId-2', courseId: courseId, fileName: 'Lesson 2: Core Concepts', filePath: 'demo/lesson-2.pdf', fileType: 'pdf', description: 'The core concepts and vocabulary students need.'),
        LearningMaterial(id: 'demo-$courseId-3', courseId: courseId, fileName: 'Lesson 3: Application', filePath: 'demo/lesson-3.pdf', fileType: 'pdf', description: 'Practice applying concepts to realistic scenarios.'),
      ];
    }

    return materials;
  }

  Future<void> updateMaterial({
    required String id,
    required String fileName,
    required String filePath,
    required String fileType,
    String? description,
  }) async {
    await supabase.from("learning_materials").update({
      "file_name": fileName,
      "file_path": filePath,
      "file_type": fileType,
      "description": description,
    }).eq("id", id);
  }

  Future<void> deleteMaterial(String id) async {
    await supabase.from("learning_materials").delete().eq("id", id);
  }
}

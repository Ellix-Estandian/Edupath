import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/quiz.dart';
import '../../models/quiz_answer.dart';
import '../../models/quiz_question.dart';
import 'notification_service.dart';

class QuizService {
  final supabase = Supabase.instance.client;
  final notificationService = NotificationService();
  // ===========================
  // QUIZ CRUD
  // ===========================

  Future<List<Quiz>> getQuizzes(String courseId) async {
    final response = await supabase
        .from("quizzes")
        .select()
        .eq("course_id", courseId)
        .order("created_at");

    return response.map<Quiz>((e) => Quiz.fromJson(e)).toList();
  }

  Future<void> createQuiz({
    required String courseId,
    required String title,
    required String description,
  }) async {
    // Create the quiz
    await supabase.from("quizzes").insert({
      "course_id": courseId,
      "title": title,
      "description": description,
    });

    // Get all students enrolled in the course
    final enrollments = await supabase
        .from("enrollments")
        .select("student_id")
        .eq("course_id", courseId);

    // Notify every student
    for (final enrollment in enrollments) {
      await notificationService.createNotification(
        userId: enrollment["student_id"],
        title: "New Quiz Available",
        message: "A new quiz \"$title\" has been added to one of your courses.",
      );
    }
  }

  Future<void> createManualAssessment({
    required String courseId,
    required String title,
    required String assessmentType,
    required List<Map<String, dynamic>> questions,
    required int durationMinutes,
    required DateTime availableFrom,
    required DateTime availableUntil,
    required bool allowChatbot,
    required bool includeAnswerKey,
  }) async {
    final assessment = await supabase.from('quizzes').insert({
      'course_id': courseId,
      'title': title,
      'description': 'Manually created $assessmentType',
      'assessment_type': assessmentType,
      'duration_minutes': durationMinutes,
      'available_from': availableFrom.toUtc().toIso8601String(),
      'available_until': availableUntil.toUtc().toIso8601String(),
      'allow_chatbot': allowChatbot,
      'include_answer_key': includeAnswerKey,
    }).select().single();
    final assessmentId = assessment['id'] as String;
    for (final item in questions) {
      final question = await supabase.from('quiz_questions').insert({
        'quiz_id': assessmentId,
        'question': item['question'],
        'part_name': item['part_name'] ?? 'Part 1',
      }).select().single();
      final choices = Map<String, String>.from(item['choices'] as Map);
      for (final entry in choices.entries) {
        if (entry.value.trim().isEmpty) continue;
        await supabase.from('quiz_answers').insert({
          'question_id': question['id'],
          'answer': entry.value.trim(),
          'is_correct': entry.key == item['answer'],
        });
      }
    }
  }

  Future<void> updateQuiz({
    required String id,
    required String title,
    required String description,
  }) async {
    await supabase.from("quizzes").update({
      "title": title,
      "description": description,
    }).eq("id", id);
  }

  Future<void> deleteQuiz(String id) async {
    await supabase.from("quizzes").delete().eq("id", id);
  }

  // ===========================
  // QUESTIONS
  // ===========================

  Future<List<QuizQuestion>> getQuestions(String quizId) async {
    final response = await supabase
        .from("quiz_questions")
        .select()
        .eq("quiz_id", quizId)
        .order("created_at");

    return response.map<QuizQuestion>((e) => QuizQuestion.fromJson(e)).toList();
  }

  Future<void> createQuestion({
    required String quizId,
    required String question,
  }) async {
    await supabase.from("quiz_questions").insert({
      "quiz_id": quizId,
      "question": question,
    });
  }

  Future<void> updateQuestion({
    required String id,
    required String question,
  }) async {
    await supabase.from("quiz_questions").update({
      "question": question,
    }).eq("id", id);
  }

  Future<void> deleteQuestion(String id) async {
    await supabase.from("quiz_questions").delete().eq("id", id);
  }

  // ===========================
  // ANSWERS
  // ===========================

  Future<List<QuizAnswer>> getAnswers(String questionId) async {
    final response = await supabase
        .from("quiz_answers")
        .select()
        .eq("question_id", questionId);

    return response.map<QuizAnswer>((e) => QuizAnswer.fromJson(e)).toList();
  }

  Future<void> createAnswer({
    required String questionId,
    required String answer,
    required bool isCorrect,
  }) async {
    if (isCorrect) {
      await supabase
          .from("quiz_answers")
          .update({"is_correct": false}).eq("question_id", questionId);
    }

    await supabase.from("quiz_answers").insert({
      "question_id": questionId,
      "answer": answer,
      "is_correct": isCorrect,
    });
  }

  Future<void> updateAnswer({
    required String id,
    required String answer,
    required bool isCorrect,
  }) async {
    if (isCorrect) {
      final existing = await supabase
          .from("quiz_answers")
          .select("question_id")
          .eq("id", id)
          .single();

      final questionId = existing["question_id"];

      await supabase
          .from("quiz_answers")
          .update({"is_correct": false}).eq("question_id", questionId);
    }

    await supabase.from("quiz_answers").update({
      "answer": answer,
      "is_correct": isCorrect,
    }).eq("id", id);
  }

  Future<void> deleteAnswer(String id) async {
    await supabase.from("quiz_answers").delete().eq("id", id);
  }

  // ===========================
  // STUDENT
  // ===========================

  Future<String> createAttempt({
    required String quizId,
    required String studentId,
    required int totalItems,
  }) async {
    final response = await supabase
        .from("quiz_attempts")
        .insert({
          "quiz_id": quizId,
          "student_id": studentId,
          "score": 0,
          "total_items": totalItems,
        })
        .select()
        .single();

    return response["id"];
  }

  Future<void> saveStudentAnswer({
    required String attemptId,
    required String questionId,
    required String selectedAnswerId,
  }) async {
    await supabase.from("quiz_attempt_answers").insert({
      "attempt_id": attemptId,
      "question_id": questionId,
      "selected_answer_id": selectedAnswerId,
    });
  }

  Future<void> updateScore({
    required String attemptId,
    required int score,
  }) async {
    await supabase.from("quiz_attempts").update({
      "score": score,
    }).eq("id", attemptId);
  }

  Future<List<Map<String, dynamic>>> getQuizResults(String quizId) async {
    final response = await supabase.from("quiz_attempts").select('''
        score,
        total_items,
        submitted_at,
        profiles!quiz_attempts_student_id_fkey(
          full_name,
          email
        )
      ''').eq("quiz_id", quizId).order("submitted_at", ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Correct-response rate for each saved assessment part/learning objective.
  /// A rate below 60% is a focus area; 75% or above is a student strength.
  Future<List<Map<String, dynamic>>> getPartAnalytics(String quizId) async {
    if (quizId.startsWith('demo-')) return _demoPartAnalytics();
    final questionsResponse = await supabase
        .from('quiz_questions')
        .select('id, question, part_name, learning_objective')
        .eq('quiz_id', quizId);
    final questions = List<Map<String, dynamic>>.from(questionsResponse);
    if (questions.isEmpty) return _demoPartAnalytics();

    final questionIds = questions.map((question) => question['id']).toList();
    final answersResponse = await supabase
        .from('quiz_answers')
        .select('id, question_id, is_correct')
        .inFilter('question_id', questionIds);
    final correctAnswerIds = <String>{
      for (final answer in answersResponse)
        if (answer['is_correct'] == true) answer['id'] as String,
    };

    final attemptsResponse = await supabase
        .from('quiz_attempts')
        .select('id')
        .eq('quiz_id', quizId);
    final attemptIds = attemptsResponse.map((attempt) => attempt['id']).toList();
    if (attemptIds.isEmpty) return _demoPartAnalytics();

    final submittedResponse = await supabase
        .from('quiz_attempt_answers')
        .select('question_id, selected_answer_id')
        .inFilter('attempt_id', attemptIds);
    final submitted = List<Map<String, dynamic>>.from(submittedResponse);

    final grouped = <String, Map<String, dynamic>>{};
    for (final question in questions) {
      final partName = question['part_name']?.toString() ?? 'Part 1';
      final objective = question['learning_objective']?.toString() ?? '';
      final key = '$partName\u0000$objective';
      final entry = grouped.putIfAbsent(key, () => {
            'part_name': partName,
            'learning_objective': objective,
            'questions': <String>{},
            'correct': 0,
            'responses': 0,
          });
      (entry['questions'] as Set<String>).add(question['id'] as String);
    }

    for (final response in submitted) {
      final questionId = response['question_id'] as String?;
      if (questionId == null) continue;
      for (final entry in grouped.values) {
        if ((entry['questions'] as Set<String>).contains(questionId)) {
          entry['responses'] = (entry['responses'] as int) + 1;
          if (correctAnswerIds.contains(response['selected_answer_id'])) {
            entry['correct'] = (entry['correct'] as int) + 1;
          }
          break;
        }
      }
    }

    return grouped.values.map((entry) {
      final totalPossible = (entry['questions'] as Set<String>).length * attemptIds.length;
      final correct = entry['correct'] as int;
      final rate = totalPossible == 0 ? 0.0 : correct / totalPossible;
      return {
        'part_name': entry['part_name'],
        'learning_objective': entry['learning_objective'],
        'correct_rate': rate,
        'responses': entry['responses'],
        'total_possible': totalPossible,
      };
    }).toList()
      ..sort((a, b) => (a['correct_rate'] as double).compareTo(b['correct_rate'] as double));
  }

  List<Map<String, dynamic>> _demoPartAnalytics() => [
        {
          'part_name': 'Part 1 · Core concepts',
          'learning_objective': 'Explain the fundamental concepts from the lesson.',
          'correct_rate': .84,
          'responses': 42,
          'total_possible': 50,
          'is_demo': true,
        },
        {
          'part_name': 'Part 2 · Application',
          'learning_objective': 'Apply the concepts to a short scenario.',
          'correct_rate': .56,
          'responses': 28,
          'total_possible': 50,
          'is_demo': true,
        },
        {
          'part_name': 'Part 3 · Analysis',
          'learning_objective': 'Analyze the best solution for a given case.',
          'correct_rate': .68,
          'responses': 34,
          'total_possible': 50,
          'is_demo': true,
        },
      ];

  Future<List<Map<String, dynamic>>> getStudentQuizHistory() async {
    final user = supabase.auth.currentUser!;

    final response = await supabase.from("quiz_attempts").select("""
        id,
        score,
        total_items,
        submitted_at,
        quizzes(
          id,
          title
        )
      """).eq("student_id", user.id).order("submitted_at", ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }
}

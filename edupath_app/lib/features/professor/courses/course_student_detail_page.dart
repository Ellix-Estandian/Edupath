import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/course.dart';

class CourseStudentDetailPage extends StatefulWidget {
  const CourseStudentDetailPage({
    super.key,
    required this.course,
    required this.student,
  });

  final Course course;
  final Map<String, dynamic> student;

  @override
  State<CourseStudentDetailPage> createState() => _CourseStudentDetailPageState();
}

class _CourseStudentDetailPageState extends State<CourseStudentDetailPage> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _attempts = [];
  List<Map<String, dynamic>> _analytics = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final quizzes = await _client.from('quizzes').select('id, title').eq('course_id', widget.course.id);
      final quizIds = quizzes.map((quiz) => quiz['id']).toList();
      if (quizIds.isNotEmpty) {
        final attempts = await _client
            .from('quiz_attempts')
            .select('id, quiz_id, score, total_items, submitted_at')
            .eq('student_id', widget.student['id'])
            .inFilter('quiz_id', quizIds)
            .order('submitted_at', ascending: false);
        final names = {for (final quiz in quizzes) quiz['id']: quiz['title']};
        _attempts = List<Map<String, dynamic>>.from(attempts)
          ..forEach((attempt) => attempt['title'] = names[attempt['quiz_id']] ?? 'Assessment');
        _analytics = await _loadAnalytics(quizIds, _attempts.map((item) => item['id']).toList());
      }
    } catch (_) {
      // An empty state is clearer than exposing database errors to the professor.
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<List<Map<String, dynamic>>> _loadAnalytics(List<dynamic> quizIds, List<dynamic> attemptIds) async {
    if (attemptIds.isEmpty) return [];
    final questions = await _client
        .from('quiz_questions')
        .select('id, part_name, learning_objective')
        .inFilter('quiz_id', quizIds);
    final questionIds = questions.map((question) => question['id']).toList();
    if (questionIds.isEmpty) return [];
    final answers = await _client
        .from('quiz_answers')
        .select('id, question_id, is_correct')
        .inFilter('question_id', questionIds);
    final correctAnswers = <String>{
      for (final answer in answers)
        if (answer['is_correct'] == true) answer['id'] as String,
    };
    final submitted = await _client
        .from('quiz_attempt_answers')
        .select('question_id, selected_answer_id')
        .inFilter('attempt_id', attemptIds);
    final groups = <String, Map<String, dynamic>>{};
    for (final question in questions) {
      final part = question['part_name']?.toString() ?? 'Assessment part';
      final objective = question['learning_objective']?.toString() ?? '';
      final key = '$part\u0000$objective';
      final group = groups.putIfAbsent(key, () => {'part': part, 'objective': objective, 'questionIds': <String>{}, 'correct': 0, 'answered': 0});
      (group['questionIds'] as Set<String>).add(question['id'] as String);
    }
    for (final response in submitted) {
      final questionId = response['question_id'] as String?;
      if (questionId == null) continue;
      for (final group in groups.values) {
        if ((group['questionIds'] as Set<String>).contains(questionId)) {
          group['answered'] = (group['answered'] as int) + 1;
          if (correctAnswers.contains(response['selected_answer_id'])) {
            group['correct'] = (group['correct'] as int) + 1;
          }
          break;
        }
      }
    }
    return groups.values.map((group) {
      final answered = group['answered'] as int;
      return {
        'part': group['part'],
        'objective': group['objective'],
        'rate': answered == 0 ? 0.0 : (group['correct'] as int) / answered,
      };
    }).toList()..sort((a, b) => (a['rate'] as double).compareTo(b['rate'] as double));
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.student['full_name']?.toString().trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Student details')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(radius: 28, child: Text((name?.isNotEmpty == true ? name![0] : 'S').toUpperCase())),
                      title: Text(name?.isNotEmpty == true ? name! : 'Student'),
                      subtitle: Text(widget.student['email']?.toString() ?? ''),
                    ),
                  ),
                  if (_attempts.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _courseStandingCard(),
                  ],
                  const SizedBox(height: 20),
                  Text('Strengths and focus areas', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_analytics.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No completed assessment responses in this course yet.')))
                  else
                    ..._analytics.map(_analyticsCard),
                  const SizedBox(height: 20),
                  Text('Recent activity in this course', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_attempts.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No quiz or exam attempts yet.')))
                  else
                    ..._attempts.take(10).map((attempt) {
                      final score = (attempt['score'] as num?)?.toInt() ?? 0;
                      final total = (attempt['total_items'] as num?)?.toInt() ?? 0;
                      return Card(child: ListTile(
                        leading: const Icon(Icons.fact_check_outlined),
                        title: Text(attempt['title']?.toString() ?? 'Assessment'),
                        subtitle: Text('Submitted ${attempt['submitted_at'] ?? ''}'),
                        trailing: Text('$score / $total', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ));
                    }),
                ],
              ),
            ),
    );
  }

  Widget _analyticsCard(Map<String, dynamic> item) {
    final rate = item['rate'] as double;
    final strong = rate >= .75;
    final focus = rate < .60;
    final color = strong ? Colors.green : focus ? Colors.red : Colors.orange;
    final label = strong ? 'Strength' : focus ? 'Focus area' : 'Developing';
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(.12), child: Icon(strong ? Icons.thumb_up_outlined : focus ? Icons.flag_outlined : Icons.trending_up_rounded, color: color)),
        title: Text(item['part'] as String),
        subtitle: Text((item['objective'] as String).isEmpty ? 'No learning objective recorded.' : item['objective'] as String),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${(rate * 100).round()}%', style: TextStyle(color: color, fontWeight: FontWeight.bold)), Text(label, style: TextStyle(color: color, fontSize: 11))]),
      ),
    );
  }

  Widget _courseStandingCard() {
    final scores = _attempts.map((attempt) {
      final score = (attempt['score'] as num?)?.toDouble() ?? 0;
      final total = (attempt['total_items'] as num?)?.toDouble() ?? 0;
      return total == 0 ? 0.0 : score / total * 100;
    });
    final average = scores.reduce((a, b) => a + b) / _attempts.length;
    final passing = average >= 60;
    final color = passing ? Colors.green : Colors.red;
    return Card(
      color: color.withOpacity(.08),
      child: ListTile(
        leading: Icon(passing ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded, color: color),
        title: Text(passing ? 'Passing this course' : 'Currently failing this course'),
        subtitle: Text('Assessment average: ${average.toStringAsFixed(1)}%. Passing mark: 60%.'),
      ),
    );
  }
}

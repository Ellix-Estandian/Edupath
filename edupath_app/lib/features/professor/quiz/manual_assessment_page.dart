import 'package:flutter/material.dart';

import '../../../core/services/quiz_service.dart';
import '../../../models/course.dart';
import '../assessment_setup_page.dart';
import 'quiz_review_page.dart';

class ManualAssessmentPage extends StatefulWidget {
  const ManualAssessmentPage({super.key, required this.course});
  final Course course;

  @override
  State<ManualAssessmentPage> createState() => _ManualAssessmentPageState();
}

class _ManualAssessmentPageState extends State<ManualAssessmentPage> {
  final _service = QuizService();
  final _question = TextEditingController();
  final _choices = {
    for (final key in ['A', 'B', 'C', 'D']) key: TextEditingController()
  };
  final List<Map<String, dynamic>> _questions = [];
  String _type = 'Quiz';
  String _answer = 'A';
  bool _saving = false;

  @override
  void dispose() {
    _question.dispose();
    for (final controller in _choices.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addQuestion() {
    if (_question.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a question before adding it.')));
      return;
    }
    if (_choices.values.any((controller) => controller.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Fill in all four choices before adding the question.')));
      return;
    }
    setState(() {
      _questions.add({
        'question': _question.text.trim(),
        'choices': {
          for (final entry in _choices.entries)
            entry.key: entry.value.text.trim()
        },
        'answer': _answer,
        'part_name': 'Part 1'
      });
      _question.clear();
      for (final controller in _choices.values) {
        controller.clear();
      }
      _answer = 'A';
    });
  }

  Future<void> _reviewAndSave() async {
    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Add at least one question before reviewing the assessment.')));
      return;
    }
    final reviewed = await Navigator.push<List<Map<String, dynamic>>>(
        context,
        MaterialPageRoute(
            builder: (_) => QuizReviewPage(questions: _questions)));
    if (reviewed == null || !mounted) return;
    final setup = await Navigator.push<AssessmentSetup>(
        context,
        MaterialPageRoute(
            builder: (_) => AssessmentSetupPage(
                assessmentLabel: _type,
                initialTitle: '${widget.course.title} $_type')));
    if (setup == null) return;
    setState(() => _saving = true);
    try {
      await _service.createManualAssessment(
        courseId: widget.course.id,
        title: setup.title,
        assessmentType: _type,
        questions: reviewed,
        durationMinutes: setup.durationMinutes,
        availableFrom: setup.startsAt,
        availableUntil: setup.endsAt,
        allowChatbot: setup.allowChatbot,
        includeAnswerKey: setup.includeAnswerKey,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$_type posted successfully.')));
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not post the assessment. Please try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Assessment')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            value: _type,
            decoration: const InputDecoration(labelText: 'Assessment type'),
            items: const [
              DropdownMenuItem(value: 'Quiz', child: Text('Quiz')),
              DropdownMenuItem(value: 'Exam', child: Text('Exam')),
            ],
            onChanged: (value) => setState(() => _type = value!),
          ),
          const SizedBox(height: 18),
          Text(
            'Add questions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _question,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Question'),
          ),
          const SizedBox(height: 10),
          ..._choices.entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextField(
                controller: entry.value,
                decoration: InputDecoration(labelText: 'Choice ${entry.key}'),
              ),
            );
          }).toList(),
          DropdownButtonFormField<String>(
            value: _answer,
            decoration: const InputDecoration(labelText: 'Correct answer'),
            items: ['A', 'B', 'C', 'D'].map((key) {
              return DropdownMenuItem(value: key, child: Text(key));
            }).toList(),
            onChanged: (value) => setState(() => _answer = value!),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _addQuestion,
            icon: const Icon(Icons.add),
            label: const Text('Add question'),
          ),
          if (_questions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
                '${_questions.length} question${_questions.length == 1 ? '' : 's'} added'),
            ..._questions.asMap().entries.map((entry) {
              return ListTile(
                title: Text(entry.value['question'] as String),
                leading: Text('${entry.key + 1}.'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () =>
                      setState(() => _questions.removeAt(entry.key)),
                ),
              );
            }).toList(),
          ],
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: _saving ? null : _reviewAndSave,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.rate_review_outlined),
            label: Text(_saving ? 'Posting...' : 'Review and set up $_type'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/services/quiz_service.dart';
import '../../../models/quiz.dart';

class AnswerKeyPage extends StatefulWidget {
  const AnswerKeyPage({super.key, required this.assessment});

  final Quiz assessment;

  @override
  State<AnswerKeyPage> createState() => _AnswerKeyPageState();
}

class _AnswerKeyPageState extends State<AnswerKeyPage> {
  final _service = QuizService();
  final _searchController = TextEditingController();
  List<Map<String, String>> _keys = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.assessment.id.startsWith('demo-')) {
      _keys = const [
        {'question': 'What is the central concept introduced in the lesson?', 'answer': 'A'},
        {'question': 'Which example correctly applies the concept?', 'answer': 'C'},
        {'question': 'What is the best solution in the given case?', 'answer': 'B'},
      ];
    } else {
      final questions = await _service.getQuestions(widget.assessment.id);
      for (final question in questions) {
        final answers = await _service.getAnswers(question.id);
        final correct = answers.where((answer) => answer.isCorrect).toList();
        _keys.add({
          'question': question.question,
          'answer': correct.isEmpty ? 'No answer key available' : correct.first.answer,
        });
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredKeys = _keys.where((key) {
      final searchable = '${key['question']} ${key['answer']}'.toLowerCase();
      return searchable.contains(_query.toLowerCase());
    }).toList();
    return Scaffold(
        appBar: AppBar(title: Text('${widget.assessment.isExam ? 'Exam' : 'Quiz'} Answer Key')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _keys.isEmpty
                ? const Center(child: Text('No answer key has been added yet.'))
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value.trim()),
                          decoration: InputDecoration(
                            hintText: 'Search question or answer',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear search',
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                  ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: filteredKeys.isEmpty
                            ? const Center(child: Text('No matching answer key entries.'))
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: filteredKeys.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final key = filteredKeys[index];
                                  return Card(
                                    child: ListTile(
                                      leading: CircleAvatar(child: Text('${index + 1}')),
                                      title: Text(key['question']!),
                                      subtitle: Text('Answer: ${key['answer']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
      );
  }
}

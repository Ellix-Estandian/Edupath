import 'package:flutter/material.dart';

class ExamReviewPage extends StatefulWidget {
  const ExamReviewPage({super.key, required this.exam});

  final String exam;

  @override
  State<ExamReviewPage> createState() => _ExamReviewPageState();
}

class _ExamReviewPageState extends State<ExamReviewPage> {
  late final TextEditingController _examController;

  @override
  void initState() {
    super.initState();
    _examController = TextEditingController(text: widget.exam);
  }

  @override
  void dispose() {
    _examController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review examination')),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Review the generated questions and answer keys before continuing to assessment setup.',
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: TextField(
                controller: _examController,
                expands: true,
                maxLines: null,
                minLines: null,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                style: const TextStyle(height: 1.55),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, _examController.text.trim()),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Continue to setup'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

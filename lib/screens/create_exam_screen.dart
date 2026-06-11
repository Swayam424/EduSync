import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CreateExamScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const CreateExamScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  State<CreateExamScreen> createState() => _CreateExamScreenState();
}

class _CreateExamScreenState extends State<CreateExamScreen> {
  final _titleController = TextEditingController();
  final _topicController = TextEditingController();
  int _numQuestions = 5;
  bool _isGenerating = false;
  bool _isSaving = false;
  List<Map<String, dynamic>> _questions = [];

  static String get _groqApiKey => dotenv.env['GROQ_API_KEY'] ?? '';

  Future<void> _generateQuestions() async {
    if (_topicController.text.trim().isEmpty) return;

    setState(() {
      _isGenerating = true;
      _questions = [];
    });

    try {
      final prompt =
          'Generate $_numQuestions multiple choice questions on the topic "${_topicController.text.trim()}" '
          'for a college subject "${widget.subjectName}". '
          'Respond ONLY with a JSON array, no markdown, no preamble. '
          'Each item must have this exact format: '
          '{"question": "...", "options": {"A": "...", "B": "...", "C": "...", "D": "..."}, "correct_answer": "A"}';

      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $_groqApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {'role': 'user', 'content': prompt},
          ],
          'temperature': 0.7,
        }),
      );

      final data = jsonDecode(response.body);
      String content = data['choices'][0]['message']['content'];

      // strip markdown fences if present
      content = content.trim();
      if (content.startsWith('```')) {
        content = content.replaceAll(RegExp(r'```json|```'), '').trim();
      }

      final List parsed = jsonDecode(content);

      setState(() {
        _questions = List<Map<String, dynamic>>.from(parsed);
        _isGenerating = false;
      });
    } catch (e) {
      setState(() => _isGenerating = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Generation failed: $e')));
      }
    }
  }

  Future<void> _saveExam() async {
    if (_titleController.text.trim().isEmpty || _questions.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;

      final exam = await Supabase.instance.client
          .from('exams')
          .insert({
            'subject_id': widget.subjectId,
            'title': _titleController.text.trim(),
            'created_by': userId,
          })
          .select()
          .single();

      final questionRows = _questions.map((q) {
        return {
          'exam_id': exam['id'],
          'question_text': q['question'],
          'options': q['options'],
          'correct_answer': q['correct_answer'],
          'generated_by_ai': true,
        };
      }).toList();

      await Supabase.instance.client.from('questions').insert(questionRows);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Exam created successfully')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        title: Text(
          'New Exam — ${widget.subjectName}',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Exam Title',
              style: TextStyle(color: Color(0xFFCCCCCC), fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('e.g. Midterm Exam'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Topic / Syllabus',
              style: TextStyle(color: Color(0xFFCCCCCC), fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _topicController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('e.g. Linked lists, stacks, queues'),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text(
                  'Number of Questions',
                  style: TextStyle(color: Color(0xFFCCCCCC), fontSize: 13),
                ),
                const Spacer(),
                DropdownButton<int>(
                  value: _numQuestions,
                  dropdownColor: const Color(0xFF1A1A1A),
                  style: const TextStyle(color: Colors.white),
                  items: [5, 10, 15, 20]
                      .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _numQuestions = val);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isGenerating ? null : _generateQuestions,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF9800),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isGenerating
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Generate Questions with AI',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
            if (_questions.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                '${_questions.length} Questions Generated',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _questions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final q = _questions[index];
                  final options = Map<String, dynamic>.from(q['options']);
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF2A2A2A)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${index + 1}. ${q['question']}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...options.entries.map((e) {
                          final isCorrect = e.key == q['correct_answer'];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${e.key}. ${e.value}',
                              style: TextStyle(
                                color: isCorrect
                                    ? const Color(0xFF4CAF50)
                                    : const Color(0xFF888888),
                                fontSize: 13,
                                fontWeight: isCorrect
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveExam,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00BCD4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Publish Exam',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF555555)),
      filled: true,
      fillColor: const Color(0xFF111111),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF00BCD4), width: 1.5),
      ),
    );
  }
}

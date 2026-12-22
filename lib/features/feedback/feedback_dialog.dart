import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../app.dart';
import '../../core/widgets/studio_ui.dart';

const String _web3FormsAccessKey = 'd2429160-a7b8-4e65-8e8a-396861657745';
final Uri _web3FormsEndpoint = Uri.parse('https://api.web3forms.com/submit');

Future<bool?> showFeedbackDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (context) => const FeedbackDialog(),
  );
}

class FeedbackDialog extends StatefulWidget {
  const FeedbackDialog({super.key});

  @override
  State<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<FeedbackDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _messageController = TextEditingController();

  String _category = 'Feature Request';
  int _rating = 5;
  bool _submitting = false;
  String? _errorText;

  static const _categories = [
    'Feature Request',
    'Bug Report',
    'Question Correction',
    'General Feedback',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final response = await http.post(
        _web3FormsEndpoint,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'access_key': _web3FormsAccessKey,
          'subject': 'CEE Prep Nepal — $_category ($_rating/5)',
          'from_name': _nameController.text.trim().isEmpty
              ? 'CEE Prep Student'
              : _nameController.text.trim(),
          'email': _emailController.text.trim().isEmpty
              ? 'noreply@cee-prep-nepal.pages.dev'
              : _emailController.text.trim(),
          'category': _category,
          'rating': '$_rating / 5',
          'message': _messageController.text.trim(),
        }),
      );

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded['success'] == true) {
        if (!mounted) return;
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thanks! Your feedback was sent successfully.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        setState(() {
          _errorText = decoded['message']?.toString() ??
              'Could not send feedback. Please try again.';
        });
      }
    } catch (e) {
      setState(() {
        _errorText = 'Network error while sending feedback. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.accentOf(context);
    final muted = AppColors.mutedOf(context);

    return Dialog(
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.softBgOf(context, accent),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: AppColors.softBorderOf(context, accent)),
                      ),
                      child: Icon(
                        Icons.feedback_outlined,
                        color: accent,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Send Feedback',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Help us improve CEE Prep Nepal — report bugs, suggest features, or flag past-paper questions.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Text(
                  'Category',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                StudioFilterBar<String>(
                  items: [for (final cat in _categories) (cat, cat)],
                  selected: _category,
                  onSelected: (cat) {
                    if (!_submitting) setState(() => _category = cat);
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'Experience:',
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 8),
                    for (var star = 1; star <= 5; star++)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        onPressed: _submitting ? null : () => setState(() => _rating = star),
                        icon: Icon(
                          star <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                          color: star <= _rating ? AppColors.warning : muted,
                          size: 22,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _nameController,
                        enabled: !_submitting,
                        decoration: const InputDecoration(
                          labelText: 'Name (optional)',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        enabled: !_submitting,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email (optional)',
                          isDense: true,
                        ),
                        validator: (val) {
                          final v = val?.trim() ?? '';
                          if (v.isEmpty) return null;
                          if (!v.contains('@') || !v.contains('.')) {
                            return 'Enter valid email';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _messageController,
                  enabled: !_submitting,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Your feedback *',
                    hintText: 'Tell us what you liked, what felt confusing, or what we should add...',
                    alignLabelWithHint: true,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 5) {
                      return 'Please enter at least 5 characters.';
                    }
                    return null;
                  },
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.softBgOf(context, AppColors.danger),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.softBorderOf(context, AppColors.danger),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: AppColors.danger, size: 17),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorText!,
                            style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, size: 15),
                      label: Text(_submitting ? 'Sending...' : 'Send Feedback'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

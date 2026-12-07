import 'package:flutter/material.dart';
import '../../../core/data/models/api_models.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

class ReportProblemView extends StatefulWidget {
  final BitSaveTransaction transaction;
  const ReportProblemView({super.key, required this.transaction});

  @override
  State<ReportProblemView> createState() => _ReportProblemViewState();
}

class _ReportProblemViewState extends State<ReportProblemView> {
  final _messageController = TextEditingController();
  String _selectedReason = 'Payment not reflected';
  bool _submitting = false;

  static const List<String> _reasons = [
    'Payment not reflected',
    'Incorrect amount or rate',
    'Delayed Bitcoin delivery',
    'Failed transaction',
    'Other issue',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe the issue briefly.')),
      );
      return;
    }
    setState(() => _submitting = true);
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() => _submitting = false);

    final bs = context.bsTheme;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: bs.surface,
        title: Text('Report Prepared',
            style: AppTextStyles.heading3(color: bs.textPrimary)),
        content: Text(
          'Your issue for reference ${widget.transaction.id} has been recorded locally. Backend support ticket endpoint is pending integration.',
          style: AppTextStyles.body(color: bs.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Report a Problem'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  BitSaveKeyValueRow(
                    label: 'Transaction Reference',
                    value: widget.transaction.id,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: bs.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: bs.border),
                    ),
                    child: DropdownButtonFormField<String>(
                      value: _selectedReason,
                      dropdownColor: bs.surfaceElevated,
                      decoration: InputDecoration(
                        labelText: 'Reason',
                        labelStyle:
                            AppTextStyles.caption(color: bs.textSecondary),
                        border: InputBorder.none,
                      ),
                      style: AppTextStyles.body(color: bs.textPrimary),
                      items: _reasons
                          .map(
                              (r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedReason = v);
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  BitSaveInputField(
                    controller: _messageController,
                    label: 'Describe the problem',
                    hint:
                        'Include any helpful context (never share private keys or passwords)',
                    maxLines: 5,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BitSavePrimaryButton(
                    label: 'Submit Report',
                    isLoading: _submitting,
                    onPressed: _submit,
                  ),
                ],
              ))),
    );
  }
}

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

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text('Report Prepared', style: AppTextStyles.heading3()),
        content: Text(
          'Your issue for reference ${widget.transaction.id} has been recorded locally. Backend support ticket endpoint is pending integration.',
          style: AppTextStyles.body(color: AppColors.textSecondary),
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
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Report a Problem'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          BitSaveCard(
            child: BitSaveKeyValueRow(
              label: 'Transaction Reference',
              value: widget.transaction.id,
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          BitSaveCard(
            child: DropdownButtonFormField<String>(
              value: _selectedReason,
              dropdownColor: AppColors.surfaceElevated,
              decoration: const InputDecoration(
                labelText: 'Reason',
                labelStyle: TextStyle(color: Colors.white70),
                border: InputBorder.none,
              ),
              style: AppTextStyles.body(),
              items: _reasons
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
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
            hint: 'Include any helpful context (never share private keys or passwords)',
            maxLines: 5,
          ),
          const SizedBox(height: AppSpacing.lg),
          BitSavePrimaryButton(
            label: 'Submit Report',
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

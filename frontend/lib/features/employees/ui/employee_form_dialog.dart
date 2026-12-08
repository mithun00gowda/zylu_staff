import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../data/employee.dart';
import '../state/employee_list_controller.dart';

/// FR-18: add or edit an employee. Server-side 422 messages appear under the matching field.
class EmployeeFormDialog extends StatefulWidget {
  const EmployeeFormDialog({super.key, this.employee});

  final Employee? employee;

  @override
  State<EmployeeFormDialog> createState() => _EmployeeFormDialogState();
}

class _EmployeeFormDialogState extends State<EmployeeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.employee?.name);
  late final _code = TextEditingController(text: widget.employee?.employeeCode);
  late final _email = TextEditingController(text: widget.employee?.email);
  late final _phone = TextEditingController(text: widget.employee?.phone);
  late String? _designation = widget.employee?.designation;
  late String? _branch = widget.employee?.branch;
  late DateTime? _joiningDate = widget.employee?.joiningDate;
  late bool _active = widget.employee?.isActive ?? true;

  bool _saving = false;
  bool _submitted = false; // after the first save attempt, fields re-validate as you type
  String? _formError;
  Map<String, List<String>> _serverErrors = const {};

  bool get _isEdit => widget.employee != null;

  @override
  void dispose() {
    for (final c in [_name, _code, _email, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _server(String field) => _serverErrors[field]?.first;

  /// Once a field changes, its server error is out of date.
  void _edited(String field) {
    if (_serverErrors.containsKey(field)) setState(() => _serverErrors = {..._serverErrors}..remove(field));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _joiningDate ?? now,
      firstDate: DateTime(1990),
      lastDate: now, // can't join in the future (matches backend rule)
      helpText: 'Joining date',
    );
    if (picked != null) {
      _edited('joining_date');
      setState(() => _joiningDate = picked);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _serverErrors = const {};
      _formError = null;
      _submitted = true;
    });
    if (!_formKey.currentState!.validate()) return;

    final input = EmployeeInput(
      employeeCode: _code.text.trim(),
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text,
      designation: _designation!,
      branch: _branch,
      joiningDate: _joiningDate!,
      isActive: _active,
    );

    setState(() => _saving = true);
    final controller = context.read<EmployeeListController>();
    try {
      final saved = _isEdit ? await controller.update(widget.employee!.id, input) : await controller.create(input);
      if (mounted) Navigator.of(context).pop(saved);
    } on ValidationException catch (e) {
      setState(() => _serverErrors = e.errors);
      _formKey.currentState!.validate(); // re-run so server messages show
    } on ApiException catch (e) {
      setState(() => _formError = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lookups = context.select<EmployeeListController, Lookups>((c) => c.lookups);
    final designations = {...lookups.designations, ?_designation}.toList()..sort();
    final branches = {...lookups.branches, ?_branch}.toList()..sort();
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEdit ? 'Edit employee' : 'Add employee',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(onPressed: _saving ? null : () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_formError != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: theme.colorScheme.error, size: 18),
                              const SizedBox(width: 8),
                              Expanded(child: Text(_formError!)),
                            ],
                          ),
                        ),
                      _pair(
                        TextFormField(
                          key: const Key('field-name'),
                          controller: _name,
                          onChanged: (_) => _edited('name'),
                          decoration: const InputDecoration(labelText: 'Full name *'),
                          textCapitalization: TextCapitalization.words,
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : _server('name'),
                        ),
                        TextFormField(
                          key: const Key('field-code'),
                          controller: _code,
                          onChanged: (_) => _edited('employee_code'),
                          decoration: const InputDecoration(labelText: 'Employee code *', hintText: 'ZY-0061'),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Code is required' : _server('employee_code'),
                        ),
                      ),
                      _pair(
                        TextFormField(
                          key: const Key('field-email'),
                          controller: _email,
                          onChanged: (_) => _edited('email'),
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'Email *'),
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (value.isEmpty) return 'Email is required';
                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) return 'Enter a valid email';
                            return _server('email');
                          },
                        ),
                        TextFormField(
                          key: const Key('field-phone'),
                          controller: _phone,
                          onChanged: (_) => _edited('phone'),
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Phone'),
                          validator: (_) => _server('phone'),
                        ),
                      ),
                      _pair(
                        DropdownButtonFormField<String>(
                          key: const Key('field-designation'),
                          initialValue: _designation,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Role *'),
                          items: [for (final d in designations) DropdownMenuItem(value: d, child: Text(d))],
                          onChanged: (v) {
                            _edited('designation');
                            setState(() => _designation = v);
                          },
                          validator: (v) => v == null ? 'Choose a role' : _server('designation'),
                        ),
                        DropdownButtonFormField<String>(
                          key: const Key('field-branch'),
                          initialValue: _branch,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Branch'),
                          items: [for (final b in branches) DropdownMenuItem(value: b, child: Text(b))],
                          onChanged: (v) {
                            _edited('branch');
                            setState(() => _branch = v);
                          },
                          validator: (_) => _server('branch'),
                        ),
                      ),
                      FormField<DateTime>(
                        key: ValueKey(_joiningDate),
                        initialValue: _joiningDate,
                        validator: (_) => _joiningDate == null ? 'Joining date is required' : _server('joining_date'),
                        builder: (field) => InkWell(
                          key: const Key('field-joining-date'),
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(10),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Joining date *',
                              errorText: field.errorText,
                              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                            ),
                            child: Text(
                              _joiningDate == null ? 'Select date' : DateFormat('d MMM yyyy').format(_joiningDate!),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        key: const Key('field-active'),
                        contentPadding: EdgeInsets.zero,
                        value: _active,
                        onChanged: (v) => setState(() => _active = v),
                        title: const Text('Active employee'),
                        subtitle: const Text('Inactive staff are kept for records but never highlighted'),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.highlightBackground,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, size: 16, color: AppColors.highlightText),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Active staff with more than 5 years of service are highlighted in green automatically.',
                                style: TextStyle(fontSize: 12, color: AppColors.highlightText),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                // OverflowBar lays the buttons out in a row, or stacks them when they don't fit
                // (small phones / large accessibility text).
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowSpacing: 8,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [
                    TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
                    FilledButton(
                      key: const Key('save-employee'),
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(_isEdit ? 'Save changes' : 'Add employee'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Two fields side by side on wide dialogs, stacked on phones.
  Widget _pair(Widget a, Widget b) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 440) return Column(children: [a, const SizedBox(height: 14), b]);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ],
        );
      },
    ),
  );
}

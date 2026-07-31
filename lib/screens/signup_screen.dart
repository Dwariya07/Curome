import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:curome/state/app_state.dart';
import 'package:curome/constants/constants.dart';
import 'package:curome/models/models.dart';

class _NmcLicenseFormatter extends TextInputFormatter {
  static const _prefix = 'NMC-';

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.trim();
    final hasPrefix = raw.toUpperCase().startsWith(_prefix);
    final numericStart = hasPrefix ? _prefix.length : 0;
    final numeric = raw.substring(numericStart).replaceAll(RegExp(r'[^0-9]'), '');
    final cursor = newValue.selection.extentOffset.clamp(0, raw.length).toInt();
    final digitsBeforeCursor = raw
        .substring(numericStart, cursor < numericStart ? numericStart : cursor)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;
    final value = '$_prefix$numeric';

    return TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(
        offset: (_prefix.length + digitsBeforeCursor)
            .clamp(_prefix.length, value.length)
            .toInt(),
      ),
    );
  }
}

class _EmailFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final value = newValue.text.trim().toLowerCase();
    return TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }
}

class _SpecializationPickerSheet extends StatefulWidget {
  const _SpecializationPickerSheet({
    required this.options,
    required this.selectedValue,
    required this.accent,
  });

  final List<String> options;
  final String selectedValue;
  final Color accent;

  @override
  State<_SpecializationPickerSheet> createState() =>
      _SpecializationPickerSheetState();
}

class _SpecializationPickerSheetState
    extends State<_SpecializationPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matches = widget.options
        .where((option) => option.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return SafeArea(
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SizedBox(
          height: 460,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Select your specialization',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search specializations',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    borderSide: BorderSide(color: widget.accent, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: matches.isEmpty
                    ? const Center(child: Text('No specializations found.'))
                    : ListView.builder(
                        itemCount: matches.length,
                        itemBuilder: (context, index) {
                          final option = matches[index];
                          return ListTile(
                            title: Text(option),
                            trailing: widget.selectedValue == option
                                ? Icon(Icons.check, color: widget.accent)
                                : null,
                            onTap: () => Navigator.pop(context, option),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  Role _role = Role.patient;

  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _phoneFocusNode = FocusNode();
  final _emailCtrl = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _specializationCtrl = TextEditingController();
  final _otherSpecializationCtrl = TextEditingController();
  final _otherSpecializationFocusNode = FocusNode();
  final _licenseCtrl = TextEditingController();
  final _licenseFocusNode = FocusNode();
  final _linkedPatientCtrl = TextEditingController();
  final _otherSymptomsCtrl = TextEditingController();
  final Set<String> _selectedSymptoms = {};
  bool _isSelectingSpecialization = false;

  static const _symptomOptions = [
    'Memory lapses',
    'Confusion episodes',
    'Mood swings',
    'Sleep disturbances',
    'Aggression/agitation',
    'Other',
  ];

  static const _specializationOptions = [
    'General Practice',
    'Family Medicine',
    'Internal Medicine',
    'Geriatric Medicine',
    'Neurology',
    'Psychiatry',
    'Rehabilitation Medicine',
    'Emergency Medicine',
    'Palliative Care',
    'Other',
  ];

  String? _gender;
  bool _showPass = false;
  bool _showConfirm = false;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _phoneFocusNode.addListener(_validatePhoneOnFocusChange);
    _emailFocusNode.addListener(_validateEmailOnFocusChange);
    _otherSpecializationFocusNode
        .addListener(_validateOtherSpecializationOnFocusChange);
    _licenseFocusNode.addListener(_validateLicenseOnFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is Role) setState(() => _role = arg);
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _ageCtrl,
      _phoneCtrl,
      _emailCtrl,
      _passwordCtrl,
      _confirmCtrl,
      _specializationCtrl,
      _otherSpecializationCtrl,
      _licenseCtrl,
      _linkedPatientCtrl,
      _otherSymptomsCtrl,
    ]) {
      c.dispose();
    }
    _phoneFocusNode
      ..removeListener(_validatePhoneOnFocusChange)
      ..dispose();
    _emailFocusNode
      ..removeListener(_validateEmailOnFocusChange)
      ..dispose();
    _otherSpecializationFocusNode
      ..removeListener(_validateOtherSpecializationOnFocusChange)
      ..dispose();
    _licenseFocusNode
      ..removeListener(_validateLicenseOnFocusChange)
      ..dispose();
    super.dispose();
  }

  Color get _accent => _role == Role.doctor
      ? AppColors.indigo
      : _role == Role.caregiver
          ? AppColors.emerald
          : _role == Role.clinicAdmin
              ? AppColors.teal
              : AppColors.purple;

  String? _nepalPhoneError(String value) {
    if (!RegExp(r'^(97|98)\d{8}$').hasMatch(value)) {
      return 'Please enter a valid 10-digit Nepal mobile number.';
    }
    return null;
  }

  String? _emailError(String value) {
    final email = value.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9._+-]+@[a-z0-9-]+(?:\.[a-z0-9-]+)+$')
        .hasMatch(email)) {
      return 'Please enter a valid email address (for example, name@example.com).';
    }
    return null;
  }

  String? _licenseError(String value) {
    if (!RegExp(r'^NMC-\d{1,5}$').hasMatch(value.trim())) {
      return 'Please enter a valid Nepal Medical Council (NMC) license number.';
    }
    return null;
  }

  bool get _isOtherSpecialization => _specializationCtrl.text == 'Other';

  void _validatePhoneOnFocusChange() {
    setState(() {
      if (_phoneFocusNode.hasFocus) {
        _errors.remove('phone');
      } else {
        final error = _nepalPhoneError(_phoneCtrl.text);
        if (error == null) {
          _errors.remove('phone');
        } else {
          _errors['phone'] = error;
        }
      }
    });
  }

  void _validateEmailOnFocusChange() {
    setState(() {
      if (_emailFocusNode.hasFocus) {
        _errors.remove('email');
      } else {
        final error = _emailError(_emailCtrl.text);
        if (error == null) {
          _errors.remove('email');
        } else {
          _errors['email'] = error;
        }
      }
    });
  }

  void _validateLicenseOnFocusChange() {
    setState(() {
      if (_licenseFocusNode.hasFocus) {
        if (_licenseCtrl.text.isEmpty) {
          _licenseCtrl.value = const TextEditingValue(
            text: 'NMC-',
            selection: TextSelection.collapsed(offset: 4),
          );
        } else {
          _licenseCtrl.selection = const TextSelection.collapsed(offset: 4);
        }
        _errors.remove('license');
      } else {
        final error = _licenseError(_licenseCtrl.text);
        if (error == null) {
          _errors.remove('license');
        } else {
          _errors['license'] = error;
        }
      }
    });
  }

  void _validateOtherSpecializationOnFocusChange() {
    if (!_isOtherSpecialization) return;
    setState(() {
      if (_otherSpecializationFocusNode.hasFocus) {
        _errors.remove('otherSpecialization');
      } else if (_otherSpecializationCtrl.text.trim().isEmpty) {
        _errors['otherSpecialization'] =
            'Please enter your medical specialization.';
      } else {
        _errors.remove('otherSpecialization');
      }
    });
  }

  void _clearEmailErrorWhenValid(String value) {
    if (_errors['email'] != null && _emailError(value) == null) {
      setState(() => _errors.remove('email'));
    }
  }

  void _clearLicenseErrorWhenValid(String value) {
    if (_errors['license'] != null && _licenseError(value) == null) {
      setState(() => _errors.remove('license'));
    }
  }

  Future<void> _submit() async {
    final errors = <String, String>{};
    if (_nameCtrl.text.trim().isEmpty) {
      errors['name'] = 'Full name is required.';
    }
    final age = int.tryParse(_ageCtrl.text.trim());
    if (age == null || age < 1 || age > 120) {
      errors['age'] = 'Please enter a valid age (1–120).';
    }
    if (_gender == null) errors['gender'] = 'Please select a gender.';
    final phoneError = _nepalPhoneError(_phoneCtrl.text);
    if (phoneError != null) errors['phone'] = phoneError;
    final email = _emailCtrl.text.trim().toLowerCase();
    _emailCtrl.value = TextEditingValue(
      text: email,
      selection: TextSelection.collapsed(offset: email.length),
    );
    final emailError = _emailError(email);
    if (emailError != null) errors['email'] = emailError;
    if (_role == Role.doctor) {
      if (_specializationCtrl.text.trim().isEmpty) {
        errors['specialization'] = 'Please select your medical specialization.';
      }
      if (_isOtherSpecialization) {
        final otherSpecialization = _otherSpecializationCtrl.text.trim();
        _otherSpecializationCtrl.value = TextEditingValue(
          text: otherSpecialization,
          selection: TextSelection.collapsed(offset: otherSpecialization.length),
        );
        if (otherSpecialization.isEmpty) {
          errors['otherSpecialization'] =
              'Please enter your medical specialization.';
        }
      }
      final licenseError = _licenseError(_licenseCtrl.text);
      if (licenseError != null) errors['license'] = licenseError;
    }
    if (_role == Role.caregiver) {
      if (_linkedPatientCtrl.text.trim().isEmpty) {
        errors['linkedPatient'] = 'Patient ID is required.';
      }
    }
    final state = ref.read(appStateProvider);
    await state.ensureAuthLoaded();
    if (!mounted) return;
    if (state.accountExists(email)) {
      errors['email'] = 'An account with this email already exists.';
    }
    if (_passwordCtrl.text.isEmpty) {
      errors['password'] = 'Password is required.';
    } else if (_passwordCtrl.text.length < 6) {
      errors['password'] = 'Password must be at least 6 characters.';
    }
    if (_confirmCtrl.text.isEmpty) {
      errors['confirm'] = 'Please confirm your password.';
    } else if (_passwordCtrl.text != _confirmCtrl.text) {
      errors['confirm'] = 'Passwords do not match.';
    }

    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }

    final patientId = _role == Role.patient
        ? 'PAT-${(100000 + DateTime.now().millisecondsSinceEpoch % 900000).toString()}'
        : null;

    final account = StoredAccount(
      email: email.toLowerCase(),
      password: _passwordCtrl.text,
      role: _role,
      name: _nameCtrl.text.trim(),
      age: age,
      gender: _gender,
      phone: '+977${_phoneCtrl.text}',
      specialization: _specializationCtrl.text.trim().isEmpty
          ? null
          : _isOtherSpecialization
              ? _otherSpecializationCtrl.text.trim()
              : _specializationCtrl.text.trim(),
      licenseNumber:
          _licenseCtrl.text.trim().isEmpty ? null : _licenseCtrl.text.trim(),
      linkedPatientId: _linkedPatientCtrl.text.trim().isEmpty
          ? null
          : _linkedPatientCtrl.text.trim(),
      patientId: patientId,
      patientSymptoms: _selectedSymptoms
          .where((symptom) => symptom != 'Other')
          .toList(),
      otherPatientSymptoms: _selectedSymptoms.contains('Other') &&
              _otherSymptomsCtrl.text.trim().isNotEmpty
          ? _otherSymptomsCtrl.text.trim()
          : null,
    );

    state.signUp(account);

    if (_role == Role.patient) {
      Navigator.pushReplacementNamed(context, '/signup_success');
    } else if (_role == Role.doctor) {
      Navigator.pushReplacementNamed(context, '/doctor');
    } else if (_role == Role.clinicAdmin) {
      Navigator.pushReplacementNamed(context, '/clinic');
    } else {
      Navigator.pushReplacementNamed(context, '/caregiver');
    }
  }

  String _roleLabel(Role role) {
    switch (role) {
      case Role.doctor:
        return 'Doctor';
      case Role.caregiver:
        return 'Caregiver';
      case Role.patient:
        return 'Patient';
      case Role.clinicAdmin:
        return 'Clinic Admin';
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel = _roleLabel(_role);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.chevron_left, size: 18),
                label: const Text('Back'),
                style: TextButton.styleFrom(foregroundColor: _accent),
              ),
              const SizedBox(height: 8),
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration:
                          BoxDecoration(color: _accent, shape: BoxShape.circle),
                      child: const Icon(Icons.favorite,
                          color: Colors.white, size: 30),
                    ),
                    const SizedBox(height: 10),
                    const Text('CuroME',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3730A3))),
                    const Text('Create your account',
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
                color: Colors.white.withValues(alpha: 0.9),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Role badge
                      const Text('Your role',
                          style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: _accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(roleLabel,
                            style: TextStyle(
                                color: _accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ),
                      const SizedBox(height: 18),
                      _field('Full Name', _nameCtrl, 'Henry Winter',
                          error: _errors['name']),
                      _field('Age', _ageCtrl, '25',
                          type: TextInputType.number, error: _errors['age']),
                      _genderPicker(),
                      if (_errors['gender'] != null) _err(_errors['gender']!),
                      _phoneField(),
                      _emailField(),

                      // Doctor-specific
                      if (_role == Role.doctor) ...[
                        _specializationField(),
                        _licenseField(),
                      ],

                      // Caregiver-specific
                      if (_role == Role.caregiver) ...[
                        const SizedBox(height: 4),
                        const Text('Patient ID',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('Enter your patient\'s ID to link accounts',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey.shade500)),
                        const SizedBox(height: 6),
                        _field('', _linkedPatientCtrl, 'PAT-123456',
                            error: _errors['linkedPatient']),
                        _symptomsSection(),
                      ],

                      _passwordField('Password', _passwordCtrl, _showPass,
                          () => setState(() => _showPass = !_showPass),
                          error: _errors['password']),
                      _passwordField(
                          'Confirm Password',
                          _confirmCtrl,
                          _showConfirm,
                          () => setState(() => _showConfirm = !_showConfirm),
                          error: _errors['confirm']),

                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: AppSizes.minTouchTarget,
                        child: ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _accent,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppSizes.radiusMd),
                            ),
                          ),
                          child: const Text('Create Account',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Already have an account? ',
                              style: TextStyle(color: Colors.grey)),
                          GestureDetector(
                            onTap: () => Navigator.pushReplacementNamed(
                                context, '/signin',
                                arguments: _role),
                            child: Text('Sign In',
                                style: TextStyle(
                                    color: _accent,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _symptomsSection() {
    final otherSelected = _selectedSymptoms.contains('Other');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Linked patient symptoms',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text('Select any symptoms you have noticed.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            children: _symptomOptions.map((symptom) {
              final selected = _selectedSymptoms.contains(symptom);
              return FilterChip(
                label: Text(symptom),
                selected: selected,
                selectedColor: _accent.withValues(alpha: 0.16),
                checkmarkColor: _accent,
                labelStyle: TextStyle(
                  color: selected ? _accent : Colors.grey.shade700,
                  fontSize: 12,
                ),
                onSelected: (value) => setState(() {
                  if (value) {
                    _selectedSymptoms.add(symptom);
                  } else {
                    _selectedSymptoms.remove(symptom);
                    if (symptom == 'Other') _otherSymptomsCtrl.clear();
                  }
                }),
              );
            }).toList(),
          ),
          if (otherSelected) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _otherSymptomsCtrl,
              maxLines: 2,
              decoration: _inputDec('Describe other symptoms'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl,
    String hint, {
    TextInputType? type,
    String? error,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty) ...[
            Text(label,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
          ],
          TextField(
            controller: ctrl,
            keyboardType: type,
            decoration: _inputDec(hint),
          ),
          if (error != null) _err(error),
        ],
      ),
    );
  }

  Widget _specializationField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Specialization',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Semantics(
            button: true,
            label: 'Select your specialization',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              child: InkWell(
                onTap: _showSpecializationSelector,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                child: InputDecorator(
                  isEmpty: _specializationCtrl.text.isEmpty,
                  decoration: _inputDec('Select your specialization').copyWith(
                    suffixIcon: const Icon(Icons.arrow_drop_down),
                  ),
                  child: _specializationCtrl.text.isEmpty
                      ? null
                      : Text(_specializationCtrl.text,
                          style: const TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ),
          if (_errors['specialization'] != null)
            _err(_errors['specialization']!),
          if (_isOtherSpecialization) ...[
            const SizedBox(height: 14),
            const Text('Please specify your specialization',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: _otherSpecializationCtrl,
              focusNode: _otherSpecializationFocusNode,
              textCapitalization: TextCapitalization.words,
              onChanged: (value) {
                if (_errors['otherSpecialization'] != null &&
                    value.trim().isNotEmpty) {
                  setState(() => _errors.remove('otherSpecialization'));
                }
              },
              decoration: _inputDec('Enter your specialization'),
            ),
            if (_errors['otherSpecialization'] != null)
              _err(_errors['otherSpecialization']!),
          ],
        ],
      ),
    );
  }

  Future<void> _showSpecializationSelector() async {
    _isSelectingSpecialization = true;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SpecializationPickerSheet(
        options: _specializationOptions,
        selectedValue: _specializationCtrl.text,
        accent: _accent,
      ),
    );
    if (!mounted) return;

    _isSelectingSpecialization = false;
    setState(() {
      if (selected != null) {
        final wasOther = _isOtherSpecialization;
        _specializationCtrl.text = selected;
        if (wasOther && !_isOtherSpecialization) {
          _otherSpecializationCtrl.clear();
          _otherSpecializationFocusNode.unfocus();
          _errors.remove('otherSpecialization');
        }
      }
      if (_specializationCtrl.text.isEmpty) {
        _errors['specialization'] =
            'Please select your medical specialization.';
      } else {
        _errors.remove('specialization');
      }
    });
    if (selected == 'Other') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otherSpecializationFocusNode.requestFocus();
      });
    }
  }

  Widget _phoneField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Phone Number',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: '+977',
                    icon: const Icon(Icons.arrow_drop_down),
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    onChanged: (_) {},
                    items: const [
                      DropdownMenuItem(
                        value: '+977',
                        child: Text('🇳🇵 Nepal (+977)',
                            style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _phoneCtrl,
                  focusNode: _phoneFocusNode,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: _inputDec('9841234567').copyWith(
                    errorText: _errors['phone'],
                    errorStyle: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emailField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Email Address',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _emailCtrl,
            focusNode: _emailFocusNode,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: [_EmailFormatter()],
            onChanged: _clearEmailErrorWhenValid,
            decoration: _inputDec('henry@email.com'),
          ),
          if (_emailFocusNode.hasFocus) _hint('Example: name@example.com'),
          if (_errors['email'] != null) _err(_errors['email']!),
        ],
      ),
    );
  }

  Widget _licenseField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('License Number',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _licenseCtrl,
            focusNode: _licenseFocusNode,
            keyboardType: TextInputType.number,
            inputFormatters: [_NmcLicenseFormatter()],
            onChanged: _clearLicenseErrorWhenValid,
            decoration: _inputDec('NMC-123456'),
          ),
          if (_licenseFocusNode.hasFocus)
            _hint('Enter your Nepal Medical Council license number.'),
          if (_errors['license'] != null) _err(_errors['license']!),
        ],
      ),
    );
  }

  Widget _passwordField(
    String label,
    TextEditingController ctrl,
    bool visible,
    VoidCallback toggle, {
    String? error,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl,
            obscureText: !visible,
            decoration: _inputDec('••••••••').copyWith(
              suffixIcon: IconButton(
                icon: Icon(visible ? Icons.visibility_off : Icons.visibility,
                    color: Colors.grey),
                onPressed: toggle,
              ),
            ),
          ),
          if (error != null) _err(error),
        ],
      ),
    );
  }

  Widget _genderPicker() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Gender',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['Male', 'Female', 'Prefer not to say'].map((g) {
              final sel = _gender == g;
              return GestureDetector(
                onTap: () => setState(() => _gender = g),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? _accent : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(g,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: sel ? Colors.white : Colors.grey.shade700)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _err(String msg) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child:
            Text(msg, style: const TextStyle(color: Colors.red, fontSize: 12)),
      );

  Widget _hint(String msg) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(msg,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
      );

  InputDecoration _inputDec(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            borderSide: BorderSide(color: _accent, width: 2)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      );
}

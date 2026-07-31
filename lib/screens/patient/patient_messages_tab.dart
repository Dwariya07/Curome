import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:curome/state/app_state.dart';
import 'package:curome/constants/constants.dart';
import 'package:curome/models/models.dart';
import 'package:curome/widgets/common_widgets.dart';
import 'package:curome/screens/patient/patient_tab.dart';
import 'package:curome/screens/patient/patient_widgets.dart';

class PatientMessagesTab extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onHome;

  const PatientMessagesTab(
      {super.key, required this.onBack, required this.onHome});

  @override
  ConsumerState<PatientMessagesTab> createState() => _PatientMessagesTabState();
}

class _PatientMessagesTabState extends ConsumerState<PatientMessagesTab> {
  bool _inThread = false;
  PtMsgTab _msgTab = PtMsgTab.doctor;
  String? _selectedDoctorEmail;
  String? _selectedCaregiverEmail;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final patientId = _patientThreadId(state);
    final assignedDoctors = state.doctorsForPatient(patientId);
    final caregivers = state.caregiversForPatient(patientId);

    if (!_inThread) {
      return Column(
        children: [
          PatientPageHeader(
            title: 'Messages',
            breadcrumb: 'Home > Messages',
            onBack: widget.onBack,
            onHome: widget.onHome,
          ),
          Expanded(
            child: assignedDoctors.isEmpty && caregivers.isEmpty
                ? const EmptyState(
                    icon: Icons.forum_outlined,
                    text: 'No messages yet. Your care team will appear here.',
                  )
                : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 160),
              children: [
                const Text('Your care team',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.patientText)),
                const SizedBox(height: 4),
                const Text('Choose someone to send a message.',
                    style: TextStyle(
                        fontSize: 16, color: AppColors.patientSubtext)),
                const SizedBox(height: 16),
                for (final doctor in assignedDoctors)
                  _messageTile(
                    icon: Icons.medical_services,
                    color: AppColors.indigo,
                    title: state.doctorDisplayNameForAccount(doctor),
                    subtitle: _lastPreview(
                        state.patientDoctorThread(patientId, doctor.email)),
                    onTap: () => setState(() {
                      _msgTab = PtMsgTab.doctor;
                      _selectedDoctorEmail = doctor.email;
                      _inThread = true;
                    }),
                  ),
                for (final caregiver in caregivers)
                  _messageTile(
                    initials: _initialsFor(caregiver.name, fallback: 'C'),
                    color: AppColors.emerald,
                    title: caregiver.name,
                    subtitle: _lastPreview(state.caregiverPatientThread(patientId,
                        caregiverEmail: caregiver.email)),
                    onTap: () => setState(() {
                      _msgTab = PtMsgTab.caregiver;
                      _selectedCaregiverEmail = caregiver.email;
                      _inThread = true;
                    }),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    final isDoctor = _msgTab == PtMsgTab.doctor;
    final selectedDoctorMatches = assignedDoctors
        .where((doctor) => doctor.email == _selectedDoctorEmail)
        .toList();
    final selectedDoctor =
        selectedDoctorMatches.isEmpty ? null : selectedDoctorMatches.first;
    final thread = isDoctor
        ? (_selectedDoctorEmail == null
            ? const <ChatMessage>[]
            : state.patientDoctorThread(patientId, _selectedDoctorEmail!))
        : state.caregiverPatientThread(patientId,
            caregiverEmail: _selectedCaregiverEmail);
    final selectedCaregiver = caregivers
        .where((caregiver) => caregiver.email == _selectedCaregiverEmail)
        .toList();
    final title = isDoctor
        ? (selectedDoctor == null
            ? 'Doctor'
            : state.doctorDisplayNameForAccount(selectedDoctor))
        : (selectedCaregiver.isEmpty ? 'Caregiver' : selectedCaregiver.first.name);
    final accent = isDoctor ? AppColors.indigo : AppColors.emerald;

    return Column(
      children: [
        PatientPageHeader(
          title: title,
          breadcrumb: 'Home > Messages',
          onBack: () => setState(() => _inThread = false),
          onHome: widget.onHome,
        ),
        Expanded(
          child: thread.isEmpty
              ? const EmptyState(icon: Icons.message, text: 'No messages yet.')
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: thread.length,
                  itemBuilder: (_, i) {
                    final m = thread[i];
                    return ChatBubble(
                      text: m.text,
                      time: m.time,
                      isSelf: m.role == Role.patient,
                      selfColor: accent,
                    );
                  },
                ),
        ),
        MessageInput(
          placeholder:
              isDoctor ? 'Message your doctor...' : 'Message your caregiver...',
          accentColor: accent,
          onSend: (text) {
            if (isDoctor) {
              final doctorEmail = _selectedDoctorEmail;
              if (patientId.isEmpty || doctorEmail == null) return;
              state.sendPatientMessage(
                patientId,
                text,
                state.patientFirstName,
                Role.patient,
                doctorEmail: doctorEmail,
              );
            } else {
              final caregiverEmail = _selectedCaregiverEmail;
              if (caregiverEmail == null) return;
              state.sendPatientCaregiverMessage(text, state.patientFirstName,
                  caregiverEmail: caregiverEmail);
            }
          },
        ),
      ],
    );
  }

  Widget _messageTile({
    IconData? icon,
    String? initials,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        label: 'Message $title',
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 80),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.patientBorder),
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: color,
                    child: icon != null
                        ? Icon(icon, color: Colors.white, size: 26)
                        : Text(initials ?? '?',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 3),
                        Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.patientSubtext)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      color: AppColors.patientSubtext),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _patientThreadId(AppState state) {
    if (state.generatedPatientId.isNotEmpty) return state.generatedPatientId;
    if (state.selectedPatientId.isNotEmpty) return state.selectedPatientId;
    return state.selectedPatient?.id ?? '';
  }

  String _caregiverName(AppState state) {
    final patientId = _patientThreadId(state);
    for (final account in state.storedAccounts) {
      if (account.role == Role.caregiver &&
          account.linkedPatientId == patientId) {
        return account.name;
      }
    }
    return 'Caregiver';
  }

  String _lastPreview(List<ChatMessage> thread) {
    if (thread.isEmpty) return 'Tap to start a conversation';
    final last = thread.last;
    return last.role == Role.patient ? 'You: ${last.text}' : last.text;
  }

  String _initialsFor(String name, {required String fallback}) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return initials.isEmpty ? fallback : initials;
  }
}

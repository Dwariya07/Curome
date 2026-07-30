import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:curome/state/app_state.dart';
import 'package:curome/constants/constants.dart';
import 'package:curome/models/models.dart';
import 'package:curome/screens/patient/patient_tab.dart';

/// Parses "8:00 AM" / "20:00" style strings into minutes-from-midnight.
/// Returns -1 if it can't be parsed.
int _parseTimeToMinutes(String timeStr) {
  final match = RegExp(r'(\d{1,2}):(\d{2})\s*(AM|PM)?', caseSensitive: false)
      .firstMatch(timeStr);
  if (match == null) return -1;
  var h = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  final meridiem = (match.group(3) ?? '').toUpperCase();
  if (meridiem == 'PM' && h != 12) h += 12;
  if (meridiem == 'AM' && h == 12) h = 0;
  return h * 60 + m;
}

String _formatTwelveHourTime(String value) {
  final minutes = _parseTimeToMinutes(value);
  if (minutes < 0) return value;
  final hour = minutes ~/ 60;
  final minute = minutes % 60;
  final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
  final suffix = hour >= 12 ? 'PM' : 'AM';
  return '$displayHour:${minute.toString().padLeft(2, '0')} $suffix';
}

bool _isToday(String date) {
  final today = DateUtils.dateOnly(DateTime.now());
  final parsers = [
    DateFormat('yyyy-MM-dd'),
    DateFormat('d MMMM y'),
    DateFormat('d MMM y'),
    DateFormat('d/M/y'),
    DateFormat('dd/MM/y'),
  ];
  for (final parser in parsers) {
    try {
      if (DateUtils.isSameDay(parser.parseStrict(date), today)) return true;
    } on FormatException {
      // Try the next format used by the existing appointment data.
    }
  }
  return false;
}

class PatientHomeTab extends ConsumerWidget {
  final bool moodSubmitted;
  final int? selectedMood;
  final void Function(PatientTab tab) onNavigate;
  final Widget profileButton;

  const PatientHomeTab({
    super.key,
    required this.moodSubmitted,
    required this.selectedMood,
    required this.onNavigate,
    required this.profileButton,
  });

String getGreeting() {
  final hour = DateTime.now().hour;

  if (hour < 12) {
    return 'Good Morning,';
  } else if (hour < 17) {
    return 'Good Afternoon,';
  } else {
    return 'Good Evening,';
  }
}

  Future<void> _confirmReminder(
      BuildContext context, String id, String label, AppState state) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Mark medicine as taken?'),
            content: Text('Have you taken $label?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Not yet')),
              ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Yes, I took it')),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    state.takeMedicationReminder(id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label marked as taken. Caregiver notified.'),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final reminders = state.medicationReminders;
    Reminder? nextReminder;
    for (final r in reminders) {
      if (!r.confirmed) {
        nextReminder = r;
        break;
      }
    }
    AppointmentSlot? todayAppointment;
    for (final slot in state.confirmedSlots) {
      if (_isToday(slot.date)) {
        todayAppointment = slot;
        break;
      }
    }

    final nowMinutes = TimeOfDay.now().hour * 60 + TimeOfDay.now().minute;
    AppointmentSlot? upcomingIn1h;
    for (final s in state.confirmedSlots) {
      if (!_isToday(s.date)) continue;
      final mins = _parseTimeToMinutes(s.time);
      if (mins == -1) continue;
      final diff = mins - nowMinutes;
      if (diff >= 0 && diff <= 60) {
        upcomingIn1h = s;
        break;
      }
    }

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (upcomingIn1h != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.purple,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.notifications,
                        color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Reminder: Your appointment is in less than 1 hour at ${_formatTwelveHourTime(upcomingIn1h.time)}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              color: AppColors.purple,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          getGreeting(),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),

                        Text(
                          state.patientFirstName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                          ),
                        ),

                        Text(
                          'Today is ${DateFormat('EEEE').format(DateTime.now())}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                         ),
                        ),

                        Text(
                          DateFormat('MMMM d, yyyy').format(DateTime.now()),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  profileButton,
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Sign out',
                    child: IconButton(
                      tooltip: 'Sign out',
                      onPressed: () {
                        state.logout();
                        Navigator.pushNamedAndRemoveUntil(
                            context, '/login', (r) => false);
                      },
                      icon: const Icon(Icons.logout, color: Colors.white),
                      style: IconButton.styleFrom(
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.2)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (moodSubmitted && selectedMood != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.patientBorder),
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('How do you feel today?',
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade500,
                                  letterSpacing: 0)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(moodIcon(selectedMood!),
                                  size: 34, color: moodColors[selectedMood!]),
                              const SizedBox(width: 10),
                              Text(moodLabels[selectedMood!] ?? '',
                                  style: const TextStyle(
                                  fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.patientText)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  _tappableSummaryCard(
                    label: 'Medicines. Tap to view all medicines.',
                    onTap: () => onNavigate(PatientTab.medicines),
                    child: _medicineCard(context, state, nextReminder),
                  ),
                  const SizedBox(height: 16),
                  _tappableSummaryCard(
                    label: 'Appointments. Tap to view all appointments.',
                    onTap: () => onNavigate(PatientTab.appointments),
                    child: _appointmentCard(context, todayAppointment),
                  ),
                  const SizedBox(height: 16),
                  _navCard(
                    icon: Icons.chat_bubble_outline,
                    iconColor: AppColors.teal,
                    title: 'Need Help?',
                    subtitle: 'Questions? Talk to your helper',
                    onTap: () => onNavigate(PatientTab.chatbot),
                  ),
                  const SizedBox(height: 16),
                  _navCard(
                    icon: Icons.phone_in_talk,
                    iconColor: AppColors.indigo,
                    title: 'Talk to Caregiver',
                    subtitle: 'Call or message your caregiver',
                    onTap: () => onNavigate(PatientTab.messages),
                  ),
                  const SizedBox(height: 160),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _medicineCard(
      BuildContext context, AppState state, Reminder? nextReminder) {
    if (nextReminder == null) {
      return Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 120),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.patientBg,
          border: Border.all(color: AppColors.patientBorder, width: 2),
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        ),
        child: Row(
          children: [
            Icon(Icons.medication_outlined,
                size: 32, color: AppColors.patientAmber),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Medicines',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.patientText)),
                  SizedBox(height: 4),
                  Text("You don't need to take any medicine right now.",
                      style: TextStyle(fontSize: 16, color: AppColors.patientText)),
                  SizedBox(height: 4),
                  Text('Tap to view all medicines.',
                      style: TextStyle(fontSize: 16, color: Color(0xFF555555))),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final reminder = nextReminder;
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          border: Border.all(color: const Color(0xFFD97706), width: 2),
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.medication, color: Color(0xFFD97706)),
                const SizedBox(width: 8),
                Text('Your next medicine, ${state.patientFirstName}:',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF92400E))),
              ],
            ),
            const SizedBox(height: 10),
            Text(reminder.label,
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.patientText)),
            Text(reminder.time,
                style: const TextStyle(fontSize: 16, color: Color(0xFF555555))),
            if (reminder.date.isNotEmpty)
              Text(reminder.date,
                  style:
                      const TextStyle(fontSize: 14, color: Color(0xFF777777))),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                onPressed: () => _confirmReminder(
                    context, reminder.id, reminder.label, state),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd)),
                ),
                icon: const Icon(Icons.check_circle, color: Colors.white),
                label: const Text('I took this medicine',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      );
  }

  Widget _appointmentCard(
      BuildContext context, AppointmentSlot? appointment) {
    final textScaler = MediaQuery.textScalerOf(context);
    if (appointment == null) {
      return _statusCard(
        icon: Icons.calendar_today_outlined,
        title: 'Appointments',
        message: 'You have no appointments today.',
        secondary: 'Tap to view all appointments.',
      );
    }
    return Semantics(
      label: 'Today\'s appointment at ${appointment.time}',
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 120),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F3FF),
          border: Border.all(color: AppColors.purple, width: 2),
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your appointment today',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.patientText)),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.schedule, size: 28, color: AppColors.purple),
                const SizedBox(width: 10),
                Text(_formatTwelveHourTime(appointment.time),
                    textScaler: textScaler,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.patientText)),
              ],
            ),
            if (appointment.title?.isNotEmpty ?? false) ...[
              const SizedBox(height: 4),
              Text(appointment.title!,
                  style: const TextStyle(
                      fontSize: 16, color: AppColors.patientText)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusCard({
    required IconData icon,
    required String title,
    required String message,
    String? secondary,
  }) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 120),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.patientBorder, width: 2),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Row(
        children: [
          Icon(icon, size: 32, color: AppColors.purple),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.patientText)),
                const SizedBox(height: 4),
                Text(message,
                    style: const TextStyle(
                        fontSize: 16, color: AppColors.patientText)),
                if (secondary != null) ...[
                  const SizedBox(height: 4),
                  Text(secondary,
                      style: const TextStyle(
                          fontSize: 16, color: Color(0xFF555555))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tappableSummaryCard({
    required String label,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          child: child,
        ),
      ),
    );
  }

  Widget _navCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        onTap: onTap,
          child: Container(
          constraints: const BoxConstraints(minHeight: 120),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.patientBorder, width: 2),
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          child: Row(
            children: [
              Icon(icon, size: 32, color: iconColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: AppColors.patientText)),
                  Text(subtitle,
                      style: const TextStyle(
                            fontSize: 16, color: Color(0xFF555555))),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

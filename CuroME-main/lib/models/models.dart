import 'package:uuid/uuid.dart';

const _uuid = Uuid();
String newId() => _uuid.v4().substring(0, 8);

// lib/models/models.dart
enum Role { doctor, caregiver, patient, clinicAdmin }

Role roleFromString(String s) =>
    Role.values.firstWhere((r) => r.name == s, orElse: () => Role.patient);

enum SlotStatus {
  available,
  pendingCaregiver,
  pendingDoctor,
  pendingCancellation,
  confirmed,
  cancelled,
  completed,
}

SlotStatus slotStatusFromString(String s) => SlotStatus.values.firstWhere(
      (status) => status.name == s,
      orElse: () => SlotStatus.available,
    );

const Map<SlotStatus, String> slotStatusLabel = {
  SlotStatus.available: 'Available',
  SlotStatus.pendingCaregiver: 'Pending Caregiver',
  SlotStatus.pendingDoctor: 'Pending Doctor',
  SlotStatus.pendingCancellation: 'Pending Cancellation',
  SlotStatus.confirmed: 'Confirmed',
  SlotStatus.cancelled: 'Cancelled',
  SlotStatus.completed: 'Completed',
};

enum Priority { low, medium, high }

Priority priorityFromString(String s) => Priority.values.firstWhere(
      (priority) => priority.name == s,
      orElse: () => Priority.medium,
    );

enum FollowUpSchedule { weekly, fortnightly, monthly, custom }

FollowUpSchedule? followUpScheduleFromString(String? s) {
  if (s == null || s.isEmpty || s == 'one-time') return null;
  for (final schedule in FollowUpSchedule.values) {
    if (schedule.name == s) return schedule;
  }
  return null;
}

class AuditLogEntry {
  final String action;
  final String by;
  final String role;
  final String at;
  final String? note;

  AuditLogEntry({
    required this.action,
    required this.by,
    required this.role,
    required this.at,
    this.note,
  });

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) => AuditLogEntry(
        action: (json['action'] ?? '').toString(),
        by: (json['by'] ?? '').toString(),
        role: (json['role'] ?? '').toString(),
        at: (json['at'] ?? '').toString(),
        note: json['note']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'action': action,
        'by': by,
        'role': role,
        'at': at,
        'note': note,
      };
}

class AppointmentSlot {
  final String id;
  final String doctorId;
  String date;
  String time;
  int duration;
  SlotStatus status;
  String? patientId;
  String? caregiverId;
  String? title;
  FollowUpSchedule? followUpSchedule;
  String? cancelReason;
  String? approvalNote;
  bool published;
  String? seriesId;
  bool escalated;
  String? caregiverEmail;
  List<AuditLogEntry> log;
  

  AppointmentSlot({
    required this.id,
    required this.doctorId,
    required this.date,
    required this.time,
    this.duration = 30,
    this.status = SlotStatus.available,
    this.patientId,
    this.caregiverId,
    this.title,
    this.followUpSchedule,
    this.cancelReason,
    this.approvalNote,
    this.published = false,
    this.seriesId,
    this.escalated = false,
    this.caregiverEmail,
    List<AuditLogEntry>? log,
  }) : log = log ?? [];

  void addLog(String action, String by, String role, {String? note}) {
    log.add(AuditLogEntry(
      action: action,
      by: by,
      role: role,
      at: DateTime.now().toString(),
      note: note,
    ));
  }

  factory AppointmentSlot.fromJson(Map<String, dynamic> json) {
    final rawLog = json['log'];
    return AppointmentSlot(
      id: (json['id'] ?? newId()).toString(),
      doctorId: (json['doctorId'] ?? json['doctor_id'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      duration: int.tryParse((json['duration'] ?? 30).toString()) ?? 30,
      status: slotStatusFromString((json['status'] ?? 'available').toString()),
      patientId: json['patientId']?.toString() ?? json['patient_id']?.toString(),
      caregiverId:
          json['caregiverId']?.toString() ?? json['caregiver_id']?.toString(),
      caregiverEmail: json['caregiverEmail']?.toString() ??
          json['caregiver_email']?.toString(),
      title: json['title']?.toString(),
      followUpSchedule: followUpScheduleFromString(
        json['followUpSchedule']?.toString() ??
            json['follow_up_schedule']?.toString(),
      ),
      cancelReason:
          json['cancelReason']?.toString() ?? json['cancel_reason']?.toString(),
      approvalNote: json['approvalNote']?.toString() ??
          json['approval_note']?.toString(),
      published: json['published'] == true,
      seriesId: json['seriesId']?.toString() ?? json['series_id']?.toString(),
      escalated: json['escalated'] == true,
      log: rawLog is List
          ? rawLog
              .whereType<Map>()
              .map((row) => AuditLogEntry.fromJson(
                  Map<String, dynamic>.from(row)))
              .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
        'doctorId': doctorId,
        'date': date,
        'time': time,
        'duration': duration,
        'status': status.name,
        'patientId': patientId,
        'caregiverId': caregiverId,
        'caregiverEmail': caregiverEmail,
        'title': title,
        'followUpSchedule': followUpSchedule?.name,
        'cancelReason': cancelReason,
        'approvalNote': approvalNote,
        'published': published,
        'seriesId': seriesId,
        'escalated': escalated,
        'log': log.map((entry) => entry.toJson()).toList(),
      };
}

class AppNotification {
  final String id;
  final String text;
  final String time;
  bool read;
  final Role role;
  final String? targetAccountEmail;

  AppNotification({
    required this.id,
    required this.text,
    required this.time,
    this.read = false,
    required this.role,
    this.targetAccountEmail,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: (json['id'] ?? newId()).toString(),
        text: (json['text'] ?? '').toString(),
        time: (json['time'] ?? '').toString(),
        read: json['read'] == true,
        role: roleFromString((json['role'] ?? 'patient').toString()),
        targetAccountEmail: json['targetAccountEmail']?.toString() ??
            json['target_account_email']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'text': text,
        'time': time,
        'read': read,
        'role': role.name,
        'targetAccountEmail': targetAccountEmail,
      };
}

class Session {
  final bool loggedIn;
  final Role role;
  final String name;
  Session({required this.loggedIn, required this.role, required this.name});
}

class StoredAccount {
  final String email;
  final String password;
  final Role role;
  final String name;
  final int? age;
  final String? gender;
  final String? phone;
  final String? specialization;
  final String? licenseNumber;
  final String? linkedPatientId;
  final String? patientId;
  final bool doctorAvailable;

  StoredAccount({
    required this.email,
    required this.password,
    required this.role,
    required this.name,
    this.age,
    this.gender,
    this.phone,
    this.specialization,
    this.licenseNumber,
    this.linkedPatientId,
    this.patientId,
    this.doctorAvailable = true,
  });

  /// Used when registering a user.
  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
      'role': role.name,
      'name': name,
      'age': age,
      'gender': gender,
      'phone': phone,
      'specialization': specialization,
      'licenseNumber': licenseNumber,
      'linkedPatientId': linkedPatientId,
      'patientId': patientId,
      'doctorAvailable': doctorAvailable,
    };
  }

  /// Used after login (/users/me).
  factory StoredAccount.fromJson(Map<String, dynamic> json) {
    return StoredAccount(
      email: json['email'] ?? '',
      password: '', // Backend never returns passwords.
      role: roleFromString(
        (json['role'] ?? 'patient').toString(),
      ),
      name: json['name'] ?? '',
      age: json['age'],
      gender: json['gender'],
      phone: json['phone'],
      specialization: json['specialization'],

      // Support BOTH camelCase and snake_case
      licenseNumber:
          json['licenseNumber'] ?? json['license_number'],

      linkedPatientId:
          json['linkedPatientId'] ?? json['linked_patient_id'],

      patientId:
          json['patientId'] ?? json['patient_id'],
      doctorAvailable:
          json['doctorAvailable'] ?? json['doctor_available'] ?? true,
    );
  }
}

class PatientDoctorAssignment {
  final String id;
  final String patientId;
  final String doctorEmail;
  final String assignedAt;

  PatientDoctorAssignment({
    required this.id,
    required this.patientId,
    required this.doctorEmail,
    required this.assignedAt,
  });

  factory PatientDoctorAssignment.fromJson(Map<String, dynamic> json) =>
      PatientDoctorAssignment(
        id: (json['id'] ?? newId()).toString(),
        patientId: (json['patientId'] ?? json['patient_id'] ?? '').toString(),
        doctorEmail:
            (json['doctorEmail'] ?? json['doctor_email'] ?? '').toString(),
        assignedAt:
            (json['assignedAt'] ?? json['assigned_at'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'doctorEmail': doctorEmail,
        'assignedAt': assignedAt,
      };
}

class PatientProfile {
  final String id;
  final String name;
  final String shortName;
  final String initials;
  final int avatarColor; // ARGB int

  PatientProfile({
    required this.id,
    required this.name,
    required this.shortName,
    required this.initials,
    required this.avatarColor,
  });

  factory PatientProfile.fromJson(Map<String, dynamic> json) => PatientProfile(
        id: (json['id'] ?? json['patientId'] ?? json['patient_id'] ?? '')
            .toString(),
        name: (json['name'] ?? '').toString(),
        shortName: (json['shortName'] ?? json['short_name'] ?? json['name'] ?? '')
            .toString(),
        initials: (json['initials'] ?? 'P').toString(),
        avatarColor: int.tryParse(
              (json['avatarColor'] ?? json['avatar_color'] ?? 0xFF7C3AED)
                  .toString(),
            ) ??
            0xFF7C3AED,
      );
}

class CaregiverContact {
  final String id;
  final String name;
  final String shortName;
  final String initials;
  final int avatarColor;
  final String patientName;

  CaregiverContact({
    required this.id,
    required this.name,
    required this.shortName,
    required this.initials,
    required this.avatarColor,
    required this.patientName,
  });
}

class MoodEntry {
  final String date;
  final int mood; // 1-5
  final String label;

  MoodEntry({required this.date, required this.mood, required this.label});

  factory MoodEntry.fromJson(Map<String, dynamic> json) => MoodEntry(
        date: (json['date'] ?? '').toString(),
        mood: int.tryParse((json['mood'] ?? 3).toString()) ?? 3,
        label: (json['label'] ?? '').toString(),
      );

  Map<String, dynamic> toJson({String? patientId}) => {
        if (patientId != null) 'patientId': patientId,
        'date': date,
        'mood': mood,
        'label': label,
      };
}

class AppAppointment {
  final String id;
  final String title;
  final String date;
  final String time;
  final String patient;
  String status; // upcoming | cancelled | completed

  AppAppointment({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    required this.patient,
    this.status = 'upcoming',
  });
}

class ChatMessage {
  final String id;
  final String from;
  final String text;
  final String time;
  final Role role;
  bool isRead;

  ChatMessage({
    required this.id,
    required this.from,
    required this.text,
    required this.time,
    required this.role,
    this.isRead = true,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: (json['id'] ?? newId()).toString(),
        from: (json['from'] ?? json['senderName'] ?? '').toString(),
        text: (json['text'] ?? '').toString(),
        time: (json['time'] ?? '').toString(),
        role: roleFromString((json['role'] ?? 'patient').toString()),
        isRead: json['isRead'] ?? json['is_read'] ?? true,
      );

  Map<String, dynamic> toJson() => {
        'text': text,
        'from': from,
        'role': role.name,
        'isRead': isRead,
      };
}

class VisitNote {
  final String id;
  final String patientId;
  final String note;
  final String timestamp;
  final String from;
  final String doctorEmail;

  VisitNote({
    required this.id,
    required this.patientId,
    required this.note,
    required this.timestamp,
    required this.from,
    required this.doctorEmail,
  });

  factory VisitNote.fromJson(Map<String, dynamic> json) => VisitNote(
        id: (json['id'] ?? newId()).toString(),
        patientId: (json['patientId'] ?? json['patient_id'] ?? '').toString(),
        doctorEmail:
            (json['doctorEmail'] ?? json['doctor_email'] ?? '').toString(),
        note: (json['note'] ?? '').toString(),
        timestamp: (json['timestamp'] ?? '').toString(),
        from: (json['from'] ?? json['from_name'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'patientId': patientId,
        'doctorEmail': doctorEmail,
        'note': note,
        'timestamp': timestamp,
        'from': from,
      };
}

class Reminder {
  final String id;
  final String type; // medication | appointment
  final String label;
  final String date;
  final String time;
  final DateTime? dueAt;
  bool confirmed;
  final String? patientId;

  Reminder({
    required this.id,
    required this.type,
    required this.label,
    this.date = '',
    required this.time,
    this.dueAt,
    this.confirmed = false,
    this.patientId,
  });

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: (json['id'] ?? newId()).toString(),
        patientId: json['patientId']?.toString() ?? json['patient_id']?.toString(),
        type: (json['type'] ?? 'medication').toString(),
        label: (json['label'] ?? '').toString(),
        date: (json['date'] ?? '').toString(),
        time: (json['time'] ?? '').toString(),
        dueAt: DateTime.tryParse(
            (json['dueAt'] ?? json['due_at'] ?? '').toString()),
        confirmed: json['confirmed'] == true,
      );

  Map<String, dynamic> toJson() => {
        'patientId': patientId,
        'type': type,
        'label': label,
        'date': date,
        'time': time,
        'dueAt': dueAt?.toIso8601String(),
        'confirmed': confirmed,
      };
}

class PatientSuggestion {
  final String id;
  final String patientId;
  final String? doctorEmail;
  final String type; // activity | medication | followup
  final String text;
  final String rationale;
  final Priority priority;
  final String from;

  PatientSuggestion({
    required this.id,
    required this.patientId,
    this.doctorEmail,
    required this.type,
    required this.text,
    required this.rationale,
    required this.priority,
    required this.from,
  });

  factory PatientSuggestion.fromJson(Map<String, dynamic> json) =>
      PatientSuggestion(
        id: (json['id'] ?? newId()).toString(),
        patientId: (json['patientId'] ?? json['patient_id'] ?? '').toString(),
        doctorEmail:
            json['doctorEmail']?.toString() ?? json['doctor_email']?.toString(),
        type: (json['type'] ?? 'activity').toString(),
        text: (json['text'] ?? '').toString(),
        rationale: (json['rationale'] ?? '').toString(),
        priority: priorityFromString((json['priority'] ?? 'medium').toString()),
        from: (json['from'] ?? json['from_name'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'patientId': patientId,
        'doctorEmail': doctorEmail,
        'type': type,
        'text': text,
        'rationale': rationale,
        'priority': priority.name,
        'from': from,
      };
}

class ChatNodeOption {
  final String label;
  final String next;
  ChatNodeOption({required this.label, required this.next});
}

class ChatNode {
  final String id;
  final String text;
  final List<ChatNodeOption> options;
  ChatNode({required this.id, required this.text, this.options = const []});
}

/// Decision-tree chatbot used in the patient "Get Help" screen.
final Map<String, ChatNode> chatTree = {
  'root': ChatNode(
    id: 'root',
    text: 'Hello! I am here to help you. What do you need?',
    options: [
      ChatNodeOption(label: 'My medicine', next: 'medication'),
      ChatNodeOption(label: 'I feel upset', next: 'emotional'),
      ChatNodeOption(label: 'Call my caregiver', next: 'escalation'),
    ],
  ),
  'medication': ChatNode(
    id: 'medication',
    text: 'What do you want to know about your medicine?',
    options: [
      ChatNodeOption(label: 'What do I take?', next: 'med_list'),
      ChatNodeOption(label: 'I missed a dose', next: 'med_missed'),
      ChatNodeOption(label: 'Go back', next: 'root'),
    ],
  ),
  'med_list': ChatNode(
    id: 'med_list',
    text:
        'Please check your medicines list in the Medicines section. Always take with food and water.',
    options: [
      ChatNodeOption(label: 'Go back', next: 'medication'),
      ChatNodeOption(label: 'Home', next: 'root'),
    ],
  ),
  'med_missed': ChatNode(
    id: 'med_missed',
    text:
        'If you missed a pill, take it now if it is early. If it is nearly time for the next one, skip it. Ask your caregiver if you are unsure.',
    options: [
      ChatNodeOption(label: 'Call my caregiver', next: 'escalation'),
      ChatNodeOption(label: 'Home', next: 'root'),
    ],
  ),
  'emotional': ChatNode(
    id: 'emotional',
    text: 'I am sorry you feel that way. You are not alone. How can I help?',
    options: [
      ChatNodeOption(label: 'I feel lonely', next: 'em_lonely'),
      ChatNodeOption(label: 'I feel worried', next: 'em_anxious'),
      ChatNodeOption(label: 'Home', next: 'root'),
    ],
  ),
  'em_lonely': ChatNode(
    id: 'em_lonely',
    text:
        'It is okay to feel lonely. Your caregiver and doctor care about you very much. Would you like to call your caregiver now?',
    options: [
      ChatNodeOption(label: 'Call my caregiver', next: 'escalation'),
      ChatNodeOption(label: 'Home', next: 'root'),
    ],
  ),
  'em_anxious': ChatNode(
    id: 'em_anxious',
    text:
        'Take a slow, deep breath in through your nose. Hold it. Then breathe out slowly. You are safe. If you need help, call your caregiver.',
    options: [
      ChatNodeOption(label: 'Call my caregiver', next: 'escalation'),
      ChatNodeOption(label: 'Home', next: 'root'),
    ],
  ),
  'escalation': ChatNode(
    id: 'escalation',
    text:
        'Your caregiver will be notified right away. You can also press the big red button below for urgent help.',
    options: [
      ChatNodeOption(label: 'Return Home', next: 'root'),
    ],
  ),
};

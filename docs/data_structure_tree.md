# CuroME Data Structure Tree

This tree maps the current `CuroME-main` frontend models to `curome-backend` persistence models, schemas, and API routes.

## Role And Auth

```text
Role
|-- doctor
|-- caregiver
|-- patient
`-- clinicAdmin

StoredAccount / User
|-- id: backend-generated UUID
|-- email
|-- password: frontend-only input, stored as hashed_password in backend
|-- role: Role
|-- name
|-- age
|-- gender
|-- phone
|-- specialization: doctor
|-- licenseNumber / license_number: doctor
|-- doctorAvailable / doctor_available: doctor availability for clinic admin
|-- linkedPatientId / linked_patient_id: caregiver
|-- patientId / patient_id: patient-facing patient identifier
|-- patientSymptoms / patient_symptoms: optional caregiver/patient metadata
`-- otherPatientSymptoms / other_patient_symptoms
```

Backend:

```text
users
|-- /auth/register
|-- /auth/login
`-- /users/me
```

## Patient Directory

```text
PatientProfile
|-- id: patientId
|-- name
|-- shortName
|-- initials
`-- avatarColor

CaregiverContact
|-- id: caregiver email
|-- name
|-- shortName
|-- initials
|-- avatarColor
`-- patientName
```

Backend:

```text
users filtered by role
|-- /patients
|-- /patients/{patient_id}
|-- /doctors
`-- /doctors/{doctor_id}/availability
```

`PatientProfile` and `CaregiverContact` are derived views of `users`, not separate backend tables.

## Clinic Assignment

```text
PatientDoctorAssignment
|-- id
|-- patientId
|-- doctorEmail
`-- assignedAt
```

Backend:

```text
patient_doctor_assignments
|-- /assignments GET
|-- /assignments POST
`-- /assignments DELETE
```

The frontend passes `doctor_id`; backend resolves either doctor UUID or doctor email and stores `doctorEmail`.

## Appointment Slots

```text
AppointmentSlot
|-- id
|-- doctorId: frontend uses doctor email
|-- date
|-- time
|-- duration
|-- status
|   |-- available
|   |-- pendingCaregiver
|   |-- pendingDoctor
|   |-- pendingCancellation
|   |-- confirmed
|   |-- cancelled
|   `-- completed
|-- patientId
|-- caregiverId
|-- caregiverEmail
|-- title
|-- followUpSchedule
|-- cancelReason
|-- approvalNote
|-- published
|-- seriesId
|-- escalated
`-- log[]
    |-- action
    |-- by
    |-- role
    |-- at
    `-- note
```

Backend:

```text
appointments
|-- /doctors/{doctor_id}/slots
|-- /slots
`-- /slots/{slot_id}
```

## Mood

```text
MoodEntry
|-- id: backend-generated
|-- patientId
|-- date
|-- mood: 1..5
`-- label
```

Backend:

```text
mood_entries
|-- /patients/{patient_id}/mood GET
`-- /patients/{patient_id}/mood POST
```

## Messaging

```text
ChatMessage
|-- id
|-- threadId: API path value
|-- from
|-- text
|-- time
|-- role
`-- isRead
```

Backend:

```text
messages
|-- /messages/{thread_id} GET
`-- /messages/{thread_id} POST
```

## Suggestions

```text
PatientSuggestion
|-- id
|-- patientId
|-- doctorEmail
|-- type: activity | medication | followup
|-- text
|-- rationale
|-- priority: low | medium | high
`-- from
```

Backend:

```text
patient_suggestions
`-- /suggestions
```

## Reminders

```text
Reminder
|-- id
|-- patientId
|-- type: medication | appointment
|-- label
|-- date
|-- time
|-- dueAt
`-- confirmed
```

Backend:

```text
reminders
|-- /patients/{patient_id}/reminders
|-- /reminders
`-- /reminders/{reminder_id}
```

## Visit Notes

```text
VisitNote
|-- id
|-- patientId
|-- doctorEmail
|-- note
|-- timestamp
`-- from
```

Backend:

```text
visit_notes
|-- /patients/{patient_id}/visit-notes
`-- /visit-notes
```

## Notifications And SOS

```text
AppNotification
|-- id
|-- text
|-- time
|-- read
|-- role
`-- targetAccountEmail

SosAlert
|-- id
|-- patientId
|-- triggeredByEmail
|-- status
`-- createdAt
```

Backend:

```text
app_notifications
|-- /notifications GET
|-- /notifications POST
`-- /notifications/{notification_id}/read PATCH

sos_alerts
`-- /patients/{patient_id}/sos
```

## Static Frontend Data

```text
ChatNode
|-- id
|-- text
`-- options[]
    |-- label
    `-- next
```

The chatbot decision tree is static frontend content and has no backend table.

## Alignment Summary

```text
Aligned with API
|-- auth/users
|-- clinicAdmin role
|-- doctor list and availability
|-- patients
|-- assignment list/create/remove
|-- appointment slots
|-- mood
|-- messages
|-- suggestions
|-- reminders
|-- visit notes
|-- notifications
`-- SOS

Derived locally from users
|-- PatientProfile
`-- CaregiverContact

Frontend-only static content
`-- ChatNode chatbot tree
```

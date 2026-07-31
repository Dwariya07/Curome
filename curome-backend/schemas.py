from datetime import datetime
from typing import Any, Optional
import enum

from pydantic import AliasChoices, BaseModel, ConfigDict, EmailStr, Field


class RoleEnum(str, enum.Enum):
    PATIENT = "patient"
    CAREGIVER = "caregiver"
    DOCTOR = "doctor"
    CLINIC_ADMIN = "clinicAdmin"


class SlotStatusEnum(str, enum.Enum):
    AVAILABLE = "available"
    PENDING_CAREGIVER = "pendingCaregiver"
    PENDING_DOCTOR = "pendingDoctor"
    PENDING_CANCELLATION = "pendingCancellation"
    CONFIRMED = "confirmed"
    CANCELLED = "cancelled"
    COMPLETED = "completed"


class PriorityEnum(str, enum.Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"


class ApiModel(BaseModel):
    model_config = ConfigDict(
        from_attributes=True,
        populate_by_name=True,
        use_enum_values=True,
    )


class UserCreate(ApiModel):
    email: EmailStr
    password: str
    role: RoleEnum
    name: str
    age: Optional[int] = None
    gender: Optional[str] = None
    phone: Optional[str] = None
    specialization: Optional[str] = None
    doctor_available: bool = Field(
        default=True,
        alias="doctorAvailable",
        validation_alias=AliasChoices("doctorAvailable", "doctor_available"),
    )
    license_number: Optional[str] = Field(
        default=None,
        alias="licenseNumber",
        validation_alias=AliasChoices("licenseNumber", "license_number"),
    )
    linked_patient_id: Optional[str] = Field(
        default=None,
        alias="linkedPatientId",
        validation_alias=AliasChoices("linkedPatientId", "linked_patient_id"),
    )
    patient_id: Optional[str] = Field(
        default=None,
        alias="patientId",
        validation_alias=AliasChoices("patientId", "patient_id"),
    )
    patient_symptoms: list[str] = Field(
        default_factory=list,
        alias="patientSymptoms",
        validation_alias=AliasChoices("patientSymptoms", "patient_symptoms"),
    )
    other_patient_symptoms: Optional[str] = Field(
        default=None,
        alias="otherPatientSymptoms",
        validation_alias=AliasChoices(
            "otherPatientSymptoms",
            "other_patient_symptoms",
        ),
    )


class UserResponse(ApiModel):
    id: str
    email: EmailStr
    role: RoleEnum
    name: str
    age: Optional[int] = None
    gender: Optional[str] = None
    phone: Optional[str] = None
    specialization: Optional[str] = None
    doctor_available: Optional[bool] = Field(default=None, alias="doctorAvailable")
    license_number: Optional[str] = Field(default=None, alias="licenseNumber")
    linked_patient_id: Optional[str] = Field(default=None, alias="linkedPatientId")
    patient_id: Optional[str] = Field(default=None, alias="patientId")
    patient_symptoms: Optional[list[str]] = Field(
        default=None,
        alias="patientSymptoms",
    )
    other_patient_symptoms: Optional[str] = Field(
        default=None,
        alias="otherPatientSymptoms",
    )


class PatientProfileResponse(ApiModel):
    id: str
    name: str
    short_name: str = Field(alias="shortName")
    initials: str
    avatar_color: int = Field(alias="avatarColor")
    email: EmailStr
    caregiver_name: Optional[str] = Field(default=None, alias="caregiverName")


class MoodEntryCreate(ApiModel):
    mood: int = Field(ge=1, le=5)
    label: Optional[str] = None
    date: Optional[str] = None


class MoodEntryResponse(ApiModel):
    id: str
    patient_id: str = Field(alias="patientId")
    mood: int
    label: Optional[str] = None
    date: Optional[str] = None
    created_at: datetime = Field(alias="createdAt")


class AuditLogEntry(ApiModel):
    action: str
    by: str
    role: str
    at: str
    note: Optional[str] = None


class SlotCreate(ApiModel):
    doctor_id: str = Field(
        alias="doctorId",
        validation_alias=AliasChoices("doctorId", "doctor_id"),
    )
    date: str
    time: str
    duration: int = 30
    status: SlotStatusEnum = SlotStatusEnum.AVAILABLE
    patient_id: Optional[str] = Field(
        default=None,
        alias="patientId",
        validation_alias=AliasChoices("patientId", "patient_id"),
    )
    caregiver_id: Optional[str] = Field(
        default=None,
        alias="caregiverId",
        validation_alias=AliasChoices("caregiverId", "caregiver_id"),
    )
    caregiver_email: Optional[str] = Field(
        default=None,
        alias="caregiverEmail",
        validation_alias=AliasChoices("caregiverEmail", "caregiver_email"),
    )
    title: Optional[str] = "Appointment"
    follow_up_schedule: Optional[str] = Field(
        default=None,
        alias="followUpSchedule",
        validation_alias=AliasChoices(
            "followUpSchedule",
            "follow_up_schedule",
        ),
    )
    cancel_reason: Optional[str] = Field(
        default=None,
        alias="cancelReason",
        validation_alias=AliasChoices("cancelReason", "cancel_reason"),
    )
    approval_note: Optional[str] = Field(
        default=None,
        alias="approvalNote",
        validation_alias=AliasChoices("approvalNote", "approval_note"),
    )
    published: bool = False
    series_id: Optional[str] = Field(
        default=None,
        alias="seriesId",
        validation_alias=AliasChoices("seriesId", "series_id"),
    )
    escalated: bool = False
    log: list[dict[str, Any]] = Field(default_factory=list)


class SlotUpdate(ApiModel):
    doctor_id: Optional[str] = Field(
        default=None,
        alias="doctorId",
        validation_alias=AliasChoices("doctorId", "doctor_id"),
    )
    date: Optional[str] = None
    time: Optional[str] = None
    duration: Optional[int] = None
    status: Optional[SlotStatusEnum] = None
    patient_id: Optional[str] = Field(
        default=None,
        alias="patientId",
        validation_alias=AliasChoices("patientId", "patient_id"),
    )
    caregiver_id: Optional[str] = Field(
        default=None,
        alias="caregiverId",
        validation_alias=AliasChoices("caregiverId", "caregiver_id"),
    )
    caregiver_email: Optional[str] = Field(
        default=None,
        alias="caregiverEmail",
        validation_alias=AliasChoices("caregiverEmail", "caregiver_email"),
    )
    title: Optional[str] = None
    follow_up_schedule: Optional[str] = Field(
        default=None,
        alias="followUpSchedule",
        validation_alias=AliasChoices(
            "followUpSchedule",
            "follow_up_schedule",
        ),
    )
    cancel_reason: Optional[str] = Field(
        default=None,
        alias="cancelReason",
        validation_alias=AliasChoices("cancelReason", "cancel_reason"),
    )
    approval_note: Optional[str] = Field(
        default=None,
        alias="approvalNote",
        validation_alias=AliasChoices("approvalNote", "approval_note"),
    )
    published: Optional[bool] = None
    series_id: Optional[str] = Field(
        default=None,
        alias="seriesId",
        validation_alias=AliasChoices("seriesId", "series_id"),
    )
    escalated: Optional[bool] = None
    log: Optional[list[dict[str, Any]]] = None


class SlotResponse(SlotCreate):
    id: str


class MessageCreate(ApiModel):
    text: str
    from_name: Optional[str] = Field(
        default=None,
        alias="from",
        validation_alias=AliasChoices("from", "from_name", "senderName"),
    )
    role: Optional[RoleEnum] = None
    is_read: bool = Field(
        default=True,
        alias="isRead",
        validation_alias=AliasChoices("isRead", "is_read"),
    )


class MessageResponse(ApiModel):
    id: str
    thread_id: str = Field(alias="threadId")
    sender_email: Optional[str] = Field(default=None, alias="senderEmail")
    sender_name: Optional[str] = Field(default=None, alias="from")
    text: str
    time: Optional[str] = None
    role: Optional[RoleEnum] = None
    is_read: bool = Field(alias="isRead")
    created_at: datetime = Field(alias="createdAt")


class SuggestionCreate(ApiModel):
    patient_id: str = Field(
        alias="patientId",
        validation_alias=AliasChoices("patientId", "patient_id"),
    )
    doctor_email: Optional[str] = Field(
        default=None,
        alias="doctorEmail",
        validation_alias=AliasChoices("doctorEmail", "doctor_email"),
    )
    type: str
    text: str
    rationale: Optional[str] = ""
    priority: PriorityEnum = PriorityEnum.MEDIUM
    from_name: Optional[str] = Field(
        default=None,
        alias="from",
        validation_alias=AliasChoices("from", "from_name"),
    )


class SuggestionResponse(SuggestionCreate):
    id: str
    created_at: datetime = Field(alias="createdAt")


class AssignmentCreate(ApiModel):
    patient_id: str = Field(
        alias="patientId",
        validation_alias=AliasChoices("patientId", "patient_id"),
    )
    doctor_id: str = Field(
        alias="doctorId",
        validation_alias=AliasChoices(
            "doctorId",
            "doctor_id",
            "doctorEmail",
            "doctor_email",
        ),
    )


class AssignmentResponse(ApiModel):
    id: str
    patient_id: str = Field(alias="patientId")
    doctor_email: str = Field(alias="doctorEmail")
    assigned_at: datetime = Field(alias="assignedAt")


class DoctorAvailabilityUpdate(ApiModel):
    available: bool


class SosAlertResponse(ApiModel):
    id: str
    patient_id: str = Field(alias="patientId")
    triggered_by_email: Optional[str] = Field(default=None, alias="triggeredByEmail")
    status: str
    created_at: datetime = Field(alias="createdAt")


class ReminderCreate(ApiModel):
    patient_id: Optional[str] = Field(
        default=None,
        alias="patientId",
        validation_alias=AliasChoices("patientId", "patient_id"),
    )
    type: str
    label: str
    date: Optional[str] = ""
    time: str
    due_at: Optional[datetime] = Field(
        default=None,
        alias="dueAt",
        validation_alias=AliasChoices("dueAt", "due_at"),
    )
    confirmed: bool = False


class ReminderUpdate(ApiModel):
    patient_id: Optional[str] = Field(
        default=None,
        alias="patientId",
        validation_alias=AliasChoices("patientId", "patient_id"),
    )
    type: Optional[str] = None
    label: Optional[str] = None
    date: Optional[str] = None
    time: Optional[str] = None
    due_at: Optional[datetime] = Field(
        default=None,
        alias="dueAt",
        validation_alias=AliasChoices("dueAt", "due_at"),
    )
    confirmed: Optional[bool] = None


class ReminderResponse(ReminderCreate):
    id: str
    created_at: datetime = Field(alias="createdAt")


class VisitNoteCreate(ApiModel):
    patient_id: str = Field(
        alias="patientId",
        validation_alias=AliasChoices("patientId", "patient_id"),
    )
    doctor_email: str = Field(
        alias="doctorEmail",
        validation_alias=AliasChoices("doctorEmail", "doctor_email"),
    )
    note: str
    timestamp: Optional[str] = None
    from_name: Optional[str] = Field(
        default=None,
        alias="from",
        validation_alias=AliasChoices("from", "from_name"),
    )


class VisitNoteResponse(VisitNoteCreate):
    id: str
    created_at: datetime = Field(alias="createdAt")


class NotificationCreate(ApiModel):
    text: str
    time: Optional[str] = None
    read: bool = False
    role: RoleEnum
    target_account_email: Optional[str] = Field(
        default=None,
        alias="targetAccountEmail",
        validation_alias=AliasChoices("targetAccountEmail", "target_account_email"),
    )


class NotificationResponse(NotificationCreate):
    id: str
    created_at: datetime = Field(alias="createdAt")

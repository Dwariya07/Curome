from sqlalchemy import (
    Boolean,
    Column,
    DateTime,
    Enum,
    Integer,
    JSON,
    String,
    UniqueConstraint,
)
from database import Base
import enum
import uuid
from datetime import datetime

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

class User(Base):
    __tablename__ = "users"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    email = Column(String, unique=True, index=True, nullable=False)
    hashed_password = Column(String, nullable=False)
    role = Column(Enum(RoleEnum), nullable=False)
    
    name = Column(String, nullable=False)
    age = Column(Integer, nullable=True)
    gender = Column(String, nullable=True)
    phone = Column(String, nullable=True)

    # Doctor Specific
    specialization = Column(String, nullable=True)
    license_number = Column(String, nullable=True)
    doctor_available = Column(Boolean, default=True)

    # Patient Specific (e.g. PAT-123456)
    patient_id = Column(String, unique=True, index=True, nullable=True) 

    # Caregiver Specific
    linked_patient_id = Column(String, nullable=True)
    patient_symptoms = Column(JSON, nullable=True)
    other_patient_symptoms = Column(String, nullable=True)

class Appointment(Base):
    __tablename__ = "appointments"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    doctor_id = Column(String, nullable=False)
    patient_id = Column(String, nullable=True)
    caregiver_id = Column(String, nullable=True)
    
    title = Column(String, nullable=True)
    date = Column(String, nullable=False) 
    time = Column(String, nullable=False) 
    duration = Column(Integer, default=30)
    
    status = Column(Enum(SlotStatusEnum), default=SlotStatusEnum.AVAILABLE)
    follow_up_schedule = Column(String, nullable=True)
    approval_note = Column(String, nullable=True)
    cancel_reason = Column(String, nullable=True)
    published = Column(Boolean, default=False)
    series_id = Column(String, nullable=True)
    escalated = Column(Boolean, default=False)
    caregiver_email = Column(String, nullable=True)
    log = Column(JSON, default=list)

class MoodEntry(Base):
    __tablename__ = "mood_entries"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    patient_id = Column(String, index=True, nullable=False)
    mood = Column(Integer, nullable=False)
    label = Column(String, nullable=True)
    date = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class Message(Base):
    __tablename__ = "messages"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    thread_id = Column(String, index=True, nullable=False)
    sender_email = Column(String, nullable=True)
    sender_name = Column(String, nullable=True)
    role = Column(Enum(RoleEnum), nullable=True)
    text = Column(String, nullable=False)
    time = Column(String, nullable=True)
    is_read = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class PatientSuggestion(Base):
    __tablename__ = "patient_suggestions"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    patient_id = Column(String, index=True, nullable=False)
    doctor_email = Column(String, nullable=True)
    type = Column(String, nullable=False)
    text = Column(String, nullable=False)
    rationale = Column(String, nullable=True)
    priority = Column(Enum(PriorityEnum), default=PriorityEnum.MEDIUM)
    from_name = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class PatientDoctorAssignment(Base):
    __tablename__ = "patient_doctor_assignments"
    __table_args__ = (
        UniqueConstraint(
            "patient_id",
            "doctor_email",
            name="uq_patient_doctor_assignment",
        ),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    patient_id = Column(String, index=True, nullable=False)
    doctor_email = Column(String, index=True, nullable=False)
    assigned_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class SosAlert(Base):
    __tablename__ = "sos_alerts"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    patient_id = Column(String, index=True, nullable=False)
    triggered_by_email = Column(String, nullable=True)
    status = Column(String, default="open", nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class Reminder(Base):
    __tablename__ = "reminders"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    patient_id = Column(String, index=True, nullable=True)
    type = Column(String, nullable=False)
    label = Column(String, nullable=False)
    date = Column(String, nullable=True)
    time = Column(String, nullable=False)
    due_at = Column(DateTime, nullable=True)
    confirmed = Column(Boolean, default=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class VisitNote(Base):
    __tablename__ = "visit_notes"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    patient_id = Column(String, index=True, nullable=False)
    doctor_email = Column(String, index=True, nullable=False)
    note = Column(String, nullable=False)
    timestamp = Column(String, nullable=True)
    from_name = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class AppNotification(Base):
    __tablename__ = "app_notifications"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    text = Column(String, nullable=False)
    time = Column(String, nullable=True)
    read = Column(Boolean, default=False)
    role = Column(Enum(RoleEnum), nullable=False)
    target_account_email = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

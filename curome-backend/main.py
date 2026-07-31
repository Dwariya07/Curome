from datetime import datetime
from typing import Any

from fastapi import Depends, FastAPI, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from jose import JWTError
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from database import Base, engine, get_db
import auth
import auth_utils
import models
import schemas


def _ensure_schema_compatibility() -> None:
    """Add non-destructive columns needed by newer frontend builds."""
    if engine.dialect.name != "postgresql":
        return

    statements = [
        "ALTER TYPE roleenum ADD VALUE IF NOT EXISTS 'CLINIC_ADMIN'",
        "ALTER TYPE slotstatusenum ADD VALUE IF NOT EXISTS 'PENDING_CAREGIVER'",
        "ALTER TYPE slotstatusenum ADD VALUE IF NOT EXISTS 'PENDING_CANCELLATION'",
        "ALTER TYPE slotstatusenum ADD VALUE IF NOT EXISTS 'COMPLETED'",
        "ALTER TABLE appointments DROP CONSTRAINT IF EXISTS appointments_doctor_id_fkey",
        "ALTER TABLE appointments DROP CONSTRAINT IF EXISTS appointments_patient_id_fkey",
        "ALTER TABLE appointments DROP CONSTRAINT IF EXISTS appointments_caregiver_id_fkey",
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS patient_symptoms JSON",
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS other_patient_symptoms VARCHAR",
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS doctor_available BOOLEAN DEFAULT TRUE",
        "ALTER TABLE appointments ADD COLUMN IF NOT EXISTS follow_up_schedule VARCHAR",
        "ALTER TABLE appointments ADD COLUMN IF NOT EXISTS published BOOLEAN DEFAULT FALSE",
        "ALTER TABLE appointments ADD COLUMN IF NOT EXISTS series_id VARCHAR",
        "ALTER TABLE appointments ADD COLUMN IF NOT EXISTS escalated BOOLEAN DEFAULT FALSE",
        "ALTER TABLE appointments ADD COLUMN IF NOT EXISTS caregiver_email VARCHAR",
        "ALTER TABLE appointments ADD COLUMN IF NOT EXISTS log JSON",
    ]

    with engine.begin() as connection:
        for statement in statements:
            connection.execute(text(statement))


Base.metadata.create_all(bind=engine)
_ensure_schema_compatibility()

app = FastAPI(title="CuroME API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

optional_oauth2_scheme = OAuth2PasswordBearer(
    tokenUrl="/auth/login",
    auto_error=False,
)


def _now_display() -> str:
    return datetime.now().strftime("%I:%M %p").lstrip("0")


def _date_display(value: datetime) -> str:
    return f"{value.strftime('%b')} {value.day}"


def optional_current_user(
    token: str | None = Depends(optional_oauth2_scheme),
    db: Session = Depends(get_db),
) -> models.User | None:
    if token is None:
        return None

    try:
        email = auth_utils.get_email_from_token(token)
    except (JWTError, ValueError):
        return None

    return db.query(models.User).filter(models.User.email == email).first()



def _first_name(name: str) -> str:
    parts = [part for part in name.strip().split() if part]
    return parts[0] if parts else name


def _initials(name: str, fallback: str = "P") -> str:
    initials = "".join(part[0].upper() for part in name.strip().split()[:2] if part)
    return initials or fallback


def _mood_label(mood: int) -> str:
    return {
        1: "Very low",
        2: "Low",
        3: "Okay",
        4: "Good",
        5: "Great",
    }.get(mood, "")


def _patient_query(db: Session, patient_ref: str):
    return (
        db.query(models.User)
        .filter(
            models.User.role == models.RoleEnum.PATIENT,
            (models.User.patient_id == patient_ref) | (models.User.id == patient_ref),
        )
    )


def _get_patient(db: Session, patient_ref: str) -> models.User:
    patient = _patient_query(db, patient_ref).first()
    if patient is None:
        raise HTTPException(status_code=404, detail="Patient not found")
    return patient


def _resolve_doctor_email(db: Session, doctor_ref: str) -> str:
    doctor = (
        db.query(models.User)
        .filter(
            models.User.role == models.RoleEnum.DOCTOR,
            (models.User.email == doctor_ref) | (models.User.id == doctor_ref),
        )
        .first()
    )
    return doctor.email if doctor else doctor_ref


def _slot_to_response(slot: models.Appointment) -> schemas.SlotResponse:
    return schemas.SlotResponse(
        id=slot.id,
        doctorId=slot.doctor_id,
        date=slot.date,
        time=slot.time,
        duration=slot.duration,
        status=slot.status,
        patientId=slot.patient_id,
        caregiverId=slot.caregiver_id,
        caregiverEmail=slot.caregiver_email,
        title=slot.title,
        followUpSchedule=slot.follow_up_schedule,
        cancelReason=slot.cancel_reason,
        approvalNote=slot.approval_note,
        published=bool(slot.published),
        seriesId=slot.series_id,
        escalated=bool(slot.escalated),
        log=slot.log or [],
    )


def _assignment_to_response(
    assignment: models.PatientDoctorAssignment,
) -> schemas.AssignmentResponse:
    return schemas.AssignmentResponse(
        id=assignment.id,
        patientId=assignment.patient_id,
        doctorEmail=assignment.doctor_email,
        assignedAt=assignment.assigned_at,
    )


def _reminder_to_response(reminder: models.Reminder) -> schemas.ReminderResponse:
    return schemas.ReminderResponse(
        id=reminder.id,
        patientId=reminder.patient_id,
        type=reminder.type,
        label=reminder.label,
        date=reminder.date or "",
        time=reminder.time,
        dueAt=reminder.due_at,
        confirmed=bool(reminder.confirmed),
        createdAt=reminder.created_at,
    )


@app.post(
    "/auth/register",
    response_model=schemas.UserResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_user(user: schemas.UserCreate, db: Session = Depends(get_db)):
    db_user = db.query(models.User).filter(models.User.email == user.email).first()
    if db_user:
        raise HTTPException(status_code=400, detail="Email already registered")

    role = models.RoleEnum(user.role)
    patient_id = user.patient_id
    if role == models.RoleEnum.PATIENT and not patient_id:
        patient_id = f"PAT-{user.name[:3].upper()}{user.age or 0}"

    new_user = models.User(
        email=user.email,
        hashed_password=auth.hash_password(user.password),
        role=role,
        name=user.name,
        age=user.age,
        gender=user.gender,
        phone=user.phone,
        specialization=user.specialization,
        license_number=user.license_number,
        doctor_available=user.doctor_available,
        patient_id=patient_id if role == models.RoleEnum.PATIENT else user.patient_id,
        linked_patient_id=user.linked_patient_id,
        patient_symptoms=user.patient_symptoms,
        other_patient_symptoms=user.other_patient_symptoms,
    )

    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    return new_user


@app.post("/auth/login")
def login(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: Session = Depends(get_db),
):
    user = db.query(models.User).filter(models.User.email == form_data.username).first()
    if not user or not auth.verify_password(form_data.password, user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )

    access_token = auth_utils.create_access_token(data={"sub": user.email})
    return {"access_token": access_token, "token_type": "bearer"}


@app.get("/users/me", response_model=schemas.UserResponse)
def get_current_logged_in_user(
    current_user: models.User = Depends(auth.get_current_user),
):
    return current_user


@app.get("/patients", response_model=list[schemas.PatientProfileResponse])
def get_patients(db: Session = Depends(get_db)):
    patients = (
        db.query(models.User)
        .filter(models.User.role == models.RoleEnum.PATIENT)
        .order_by(models.User.name)
        .all()
    )
    return [
        schemas.PatientProfileResponse(
            id=patient.patient_id or patient.id,
            name=patient.name,
            shortName=_first_name(patient.name),
            initials=_initials(patient.name),
            avatarColor=0xFF7C3AED,
            email=patient.email,
            caregiverName=None,
        )
        for patient in patients
    ]


@app.get("/patients/{patient_id}", response_model=schemas.UserResponse)
def get_patient(patient_id: str, db: Session = Depends(get_db)):
    return _get_patient(db, patient_id)


@app.get("/doctors", response_model=list[schemas.UserResponse])
def get_doctors(db: Session = Depends(get_db)):
    return (
        db.query(models.User)
        .filter(models.User.role == models.RoleEnum.DOCTOR)
        .order_by(models.User.name)
        .all()
    )


@app.patch("/doctors/{doctor_id}/availability", response_model=schemas.UserResponse)
def update_doctor_availability(
    doctor_id: str,
    payload: schemas.DoctorAvailabilityUpdate,
    db: Session = Depends(get_db),
):
    doctor = (
        db.query(models.User)
        .filter(
            models.User.role == models.RoleEnum.DOCTOR,
            (models.User.email == doctor_id) | (models.User.id == doctor_id),
        )
        .first()
    )
    if doctor is None:
        raise HTTPException(status_code=404, detail="Doctor not found")

    doctor.doctor_available = payload.available
    db.commit()
    db.refresh(doctor)
    return doctor


@app.post(
    "/patients/{patient_id}/mood",
    response_model=schemas.MoodEntryResponse,
    status_code=status.HTTP_201_CREATED,
)
def post_mood_entry(
    patient_id: str,
    entry: schemas.MoodEntryCreate,
    db: Session = Depends(get_db),
):
    _get_patient(db, patient_id)
    mood_entry = models.MoodEntry(
        patient_id=patient_id,
        mood=entry.mood,
        label=entry.label or _mood_label(entry.mood),
        date=entry.date or _date_display(datetime.now()),
    )
    db.add(mood_entry)
    db.commit()
    db.refresh(mood_entry)
    return mood_entry


@app.get("/patients/{patient_id}/mood", response_model=list[schemas.MoodEntryResponse])
def get_mood_history(patient_id: str, db: Session = Depends(get_db)):
    _get_patient(db, patient_id)
    return (
        db.query(models.MoodEntry)
        .filter(models.MoodEntry.patient_id == patient_id)
        .order_by(models.MoodEntry.created_at)
        .all()
    )


@app.get("/doctors/{doctor_id}/slots", response_model=list[schemas.SlotResponse])
def get_slots(doctor_id: str, db: Session = Depends(get_db)):
    doctor_email = _resolve_doctor_email(db, doctor_id)
    slots = (
        db.query(models.Appointment)
        .filter(models.Appointment.doctor_id == doctor_email)
        .order_by(models.Appointment.date, models.Appointment.time)
        .all()
    )
    return [_slot_to_response(slot) for slot in slots]


@app.post(
    "/slots",
    response_model=schemas.SlotResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_slot(slot: schemas.SlotCreate, db: Session = Depends(get_db)):
    db_slot = models.Appointment(
        doctor_id=_resolve_doctor_email(db, slot.doctor_id),
        patient_id=slot.patient_id,
        caregiver_id=slot.caregiver_id,
        caregiver_email=slot.caregiver_email,
        title=slot.title,
        date=slot.date,
        time=slot.time,
        duration=slot.duration,
        status=models.SlotStatusEnum(slot.status),
        follow_up_schedule=slot.follow_up_schedule,
        approval_note=slot.approval_note,
        cancel_reason=slot.cancel_reason,
        published=slot.published,
        series_id=slot.series_id,
        escalated=slot.escalated,
        log=slot.log,
    )
    db.add(db_slot)
    db.commit()
    db.refresh(db_slot)
    return _slot_to_response(db_slot)


@app.patch("/slots/{slot_id}", response_model=schemas.SlotResponse)
def update_slot(
    slot_id: str,
    payload: schemas.SlotUpdate,
    db: Session = Depends(get_db),
):
    slot = db.query(models.Appointment).filter(models.Appointment.id == slot_id).first()
    if slot is None:
        raise HTTPException(status_code=404, detail="Slot not found")

    updates: dict[str, Any] = payload.model_dump(exclude_unset=True, by_alias=False)
    if "doctor_id" in updates and updates["doctor_id"] is not None:
        updates["doctor_id"] = _resolve_doctor_email(db, updates["doctor_id"])
    if "status" in updates and updates["status"] is not None:
        updates["status"] = models.SlotStatusEnum(updates["status"])

    for key, value in updates.items():
        setattr(slot, key, value)

    db.commit()
    db.refresh(slot)
    return _slot_to_response(slot)


@app.get("/messages/{thread_id}", response_model=list[schemas.MessageResponse])
def get_thread(thread_id: str, db: Session = Depends(get_db)):
    return (
        db.query(models.Message)
        .filter(models.Message.thread_id == thread_id)
        .order_by(models.Message.created_at)
        .all()
    )


@app.post(
    "/messages/{thread_id}",
    response_model=schemas.MessageResponse,
    status_code=status.HTTP_201_CREATED,
)
def send_message(
    thread_id: str,
    message: schemas.MessageCreate,
    current_user: models.User | None = Depends(optional_current_user),
    db: Session = Depends(get_db),
):
    role = None
    if message.role:
        role = models.RoleEnum(message.role)
    elif current_user:
        role = current_user.role

    db_message = models.Message(
        thread_id=thread_id,
        sender_email=current_user.email if current_user else None,
        sender_name=message.from_name or (current_user.name if current_user else None),
        role=role,
        text=message.text,
        time=_now_display(),
        is_read=message.is_read,
    )
    db.add(db_message)
    db.commit()
    db.refresh(db_message)
    return db_message


@app.post(
    "/suggestions",
    response_model=schemas.SuggestionResponse,
    status_code=status.HTTP_201_CREATED,
)
def post_suggestion(
    suggestion: schemas.SuggestionCreate,
    db: Session = Depends(get_db),
):
    _get_patient(db, suggestion.patient_id)
    db_suggestion = models.PatientSuggestion(
        patient_id=suggestion.patient_id,
        doctor_email=suggestion.doctor_email,
        type=suggestion.type,
        text=suggestion.text,
        rationale=suggestion.rationale,
        priority=models.PriorityEnum(suggestion.priority),
        from_name=suggestion.from_name,
    )
    db.add(db_suggestion)
    db.commit()
    db.refresh(db_suggestion)
    return db_suggestion


@app.get("/suggestions", response_model=list[schemas.SuggestionResponse])
def get_suggestions(
    patient_id: str | None = Query(default=None, alias="patientId"),
    doctor_email: str | None = Query(default=None, alias="doctorEmail"),
    db: Session = Depends(get_db),
):
    query = db.query(models.PatientSuggestion)
    if patient_id is not None:
        query = query.filter(models.PatientSuggestion.patient_id == patient_id)
    if doctor_email is not None:
        query = query.filter(models.PatientSuggestion.doctor_email == doctor_email)
    return query.order_by(models.PatientSuggestion.created_at.desc()).all()


@app.post(
    "/assignments",
    response_model=schemas.AssignmentResponse,
    status_code=status.HTTP_201_CREATED,
)
def assign_doctor(
    assignment: schemas.AssignmentCreate,
    db: Session = Depends(get_db),
):
    _get_patient(db, assignment.patient_id)
    doctor_email = _resolve_doctor_email(db, assignment.doctor_id)

    existing = (
        db.query(models.PatientDoctorAssignment)
        .filter(
            models.PatientDoctorAssignment.patient_id == assignment.patient_id,
            models.PatientDoctorAssignment.doctor_email == doctor_email,
        )
        .first()
    )
    if existing:
        return _assignment_to_response(existing)

    db_assignment = models.PatientDoctorAssignment(
        patient_id=assignment.patient_id,
        doctor_email=doctor_email,
    )
    db.add(db_assignment)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        existing = (
            db.query(models.PatientDoctorAssignment)
            .filter(
                models.PatientDoctorAssignment.patient_id == assignment.patient_id,
                models.PatientDoctorAssignment.doctor_email == doctor_email,
            )
            .first()
        )
        if existing:
            return _assignment_to_response(existing)
        raise

    db.refresh(db_assignment)
    return _assignment_to_response(db_assignment)


@app.get("/assignments", response_model=list[schemas.AssignmentResponse])
def get_assignments(
    patient_id: str | None = Query(default=None, alias="patientId"),
    doctor_id: str | None = Query(default=None, alias="doctorId"),
    db: Session = Depends(get_db),
):
    query = db.query(models.PatientDoctorAssignment)
    if patient_id is not None:
        query = query.filter(models.PatientDoctorAssignment.patient_id == patient_id)
    if doctor_id is not None:
        query = query.filter(
            models.PatientDoctorAssignment.doctor_email
            == _resolve_doctor_email(db, doctor_id)
        )
    assignments = query.order_by(models.PatientDoctorAssignment.assigned_at.desc()).all()
    return [_assignment_to_response(assignment) for assignment in assignments]


@app.delete("/assignments")
def delete_assignment(
    patient_id: str = Query(alias="patientId"),
    doctor_id: str = Query(alias="doctorId"),
    db: Session = Depends(get_db),
):
    doctor_email = _resolve_doctor_email(db, doctor_id)
    deleted = (
        db.query(models.PatientDoctorAssignment)
        .filter(
            models.PatientDoctorAssignment.patient_id == patient_id,
            models.PatientDoctorAssignment.doctor_email == doctor_email,
        )
        .delete(synchronize_session=False)
    )
    if deleted == 0:
        raise HTTPException(status_code=404, detail="Assignment not found")

    db.commit()
    return {"detail": "Assignment removed"}


@app.post(
    "/patients/{patient_id}/sos",
    response_model=schemas.SosAlertResponse,
    status_code=status.HTTP_201_CREATED,
)
def trigger_sos(
    patient_id: str,
    current_user: models.User | None = Depends(optional_current_user),
    db: Session = Depends(get_db),
):
    _get_patient(db, patient_id)
    alert = models.SosAlert(
        patient_id=patient_id,
        triggered_by_email=current_user.email if current_user else None,
    )
    db.add(alert)
    db.commit()
    db.refresh(alert)
    return alert


@app.get(
    "/patients/{patient_id}/reminders",
    response_model=list[schemas.ReminderResponse],
)
def get_patient_reminders(patient_id: str, db: Session = Depends(get_db)):
    _get_patient(db, patient_id)
    reminders = (
        db.query(models.Reminder)
        .filter(models.Reminder.patient_id == patient_id)
        .order_by(models.Reminder.created_at)
        .all()
    )
    return [_reminder_to_response(reminder) for reminder in reminders]


@app.post(
    "/reminders",
    response_model=schemas.ReminderResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_reminder(
    reminder: schemas.ReminderCreate,
    db: Session = Depends(get_db),
):
    if reminder.patient_id:
        _get_patient(db, reminder.patient_id)

    db_reminder = models.Reminder(
        patient_id=reminder.patient_id,
        type=reminder.type,
        label=reminder.label,
        date=reminder.date,
        time=reminder.time,
        due_at=reminder.due_at,
        confirmed=reminder.confirmed,
    )
    db.add(db_reminder)
    db.commit()
    db.refresh(db_reminder)
    return _reminder_to_response(db_reminder)


@app.patch("/reminders/{reminder_id}", response_model=schemas.ReminderResponse)
def update_reminder(
    reminder_id: str,
    payload: schemas.ReminderUpdate,
    db: Session = Depends(get_db),
):
    reminder = db.query(models.Reminder).filter(models.Reminder.id == reminder_id).first()
    if reminder is None:
        raise HTTPException(status_code=404, detail="Reminder not found")

    updates = payload.model_dump(exclude_unset=True, by_alias=False)
    if updates.get("patient_id"):
        _get_patient(db, updates["patient_id"])

    for key, value in updates.items():
        setattr(reminder, key, value)

    db.commit()
    db.refresh(reminder)
    return _reminder_to_response(reminder)


@app.get(
    "/patients/{patient_id}/visit-notes",
    response_model=list[schemas.VisitNoteResponse],
)
def get_visit_notes(patient_id: str, db: Session = Depends(get_db)):
    _get_patient(db, patient_id)
    return (
        db.query(models.VisitNote)
        .filter(models.VisitNote.patient_id == patient_id)
        .order_by(models.VisitNote.created_at.desc())
        .all()
    )


@app.post(
    "/visit-notes",
    response_model=schemas.VisitNoteResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_visit_note(
    visit_note: schemas.VisitNoteCreate,
    db: Session = Depends(get_db),
):
    _get_patient(db, visit_note.patient_id)
    db_visit_note = models.VisitNote(
        patient_id=visit_note.patient_id,
        doctor_email=visit_note.doctor_email,
        note=visit_note.note,
        timestamp=visit_note.timestamp,
        from_name=visit_note.from_name,
    )
    db.add(db_visit_note)
    db.commit()
    db.refresh(db_visit_note)
    return db_visit_note


@app.get("/notifications", response_model=list[schemas.NotificationResponse])
def get_notifications(
    role: schemas.RoleEnum | None = Query(default=None),
    target_account_email: str | None = Query(default=None, alias="targetAccountEmail"),
    db: Session = Depends(get_db),
):
    query = db.query(models.AppNotification)
    if role is not None:
        query = query.filter(models.AppNotification.role == models.RoleEnum(role))
    if target_account_email is not None:
        query = query.filter(
            (models.AppNotification.target_account_email == target_account_email)
            | (models.AppNotification.target_account_email.is_(None))
        )
    return query.order_by(models.AppNotification.created_at.desc()).all()


@app.post(
    "/notifications",
    response_model=schemas.NotificationResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_notification(
    notification: schemas.NotificationCreate,
    db: Session = Depends(get_db),
):
    db_notification = models.AppNotification(
        text=notification.text,
        time=notification.time or _now_display(),
        read=notification.read,
        role=models.RoleEnum(notification.role),
        target_account_email=notification.target_account_email,
    )
    db.add(db_notification)
    db.commit()
    db.refresh(db_notification)
    return db_notification


@app.patch("/notifications/{notification_id}/read", response_model=schemas.NotificationResponse)
def mark_notification_read(
    notification_id: str,
    db: Session = Depends(get_db),
):
    notification = (
        db.query(models.AppNotification)
        .filter(models.AppNotification.id == notification_id)
        .first()
    )
    if notification is None:
        raise HTTPException(status_code=404, detail="Notification not found")

    notification.read = True
    db.commit()
    db.refresh(notification)
    return notification


@app.get("/")
def read_root():
    return {"message": "CuroME API is running!"}


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("main:app", host="127.0.0.1", port=8000, reload=True)

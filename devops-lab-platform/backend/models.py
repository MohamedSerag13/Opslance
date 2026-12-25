import uuid
from sqlalchemy import Column, String, Boolean, Integer, ForeignKey, DateTime, Text, Index, UniqueConstraint
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from database import Base

class Group(Base):
    __tablename__ = "groups"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name = Column(String, unique=True, nullable=False)
    description = Column(Text, nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    students = relationship("Student", back_populates="group")
    group_labs = relationship("GroupLab", back_populates="group", cascade="all, delete-orphan")


class Student(Base):
    __tablename__ = "students"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    full_name = Column(String, nullable=False)
    email = Column(String, unique=True, nullable=False)
    password_hash = Column(String, nullable=False)
    group_id = Column(UUID(as_uuid=True), ForeignKey("groups.id"), nullable=True)
    is_active = Column(Boolean, default=True)
    must_reset_password = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    last_login = Column(DateTime(timezone=True), nullable=True)

    # Subscription & Billing Fields
    subscription_tier = Column(String, default="free")
    stripe_customer_id = Column(String, nullable=True)
    opt_out_completion = Column(Boolean, default=False)

    # Gamification Fields
    xp = Column(Integer, default=0)
    level = Column(Integer, default=1)
    current_streak = Column(Integer, default=0)
    longest_streak = Column(Integer, default=0)
    last_activity_date = Column(DateTime(timezone=True), nullable=True)

    group = relationship("Group", back_populates="students")
    sessions = relationship("LabSession", back_populates="student")
    achievements = relationship("StudentAchievement", back_populates="student", cascade="all, delete-orphan")


class Achievement(Base):
    __tablename__ = "achievements"

    id = Column(String, primary_key=True)
    name = Column(String, nullable=False)
    description = Column(String, nullable=True)
    icon = Column(String, nullable=True)
    xp_reward = Column(Integer, default=0)


class StudentAchievement(Base):
    __tablename__ = "student_achievements"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    student_id = Column(UUID(as_uuid=True), ForeignKey("students.id"), nullable=False)
    achievement_id = Column(String, ForeignKey("achievements.id"), nullable=False)
    earned_at = Column(DateTime(timezone=True), server_default=func.now())

    student = relationship("Student", back_populates="achievements")
    achievement = relationship("Achievement")


class DailyChallenge(Base):
    __tablename__ = "daily_challenges"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    date = Column(DateTime(timezone=True), server_default=func.now())
    lab_id = Column(String, ForeignKey("labs.id"), nullable=False)
    xp_reward = Column(Integer, default=50)

    lab = relationship("Lab")


class Lab(Base):
    __tablename__ = "labs"

    id = Column(String, primary_key=True)
    module_number = Column(Integer, nullable=False)
    module_title = Column(String, nullable=False)
    title = Column(String, nullable=False)
    difficulty = Column(String, nullable=False)
    estimated_minutes = Column(Integer, nullable=False)
    points = Column(Integer, nullable=False)
    category = Column(String, nullable=False)
    subcategory = Column(String, nullable=True)
    description = Column(Text, nullable=True)
    is_globally_active = Column(Boolean, default=True)

    # New Fields for scoring
    scenario = Column(Text, nullable=True)
    symptoms = Column(Text, nullable=True)
    mission = Column(Text, nullable=True)
    verification_command = Column(String, nullable=True)
    hints = Column(Text, nullable=True)
    acceptance_criteria = Column(Text, nullable=True)
    solution = Column(Text, nullable=True)

    group_labs = relationship("GroupLab", back_populates="lab", cascade="all, delete-orphan")


class GroupLab(Base):
    __tablename__ = "group_labs"

    group_id = Column(UUID(as_uuid=True), ForeignKey("groups.id"), primary_key=True)
    lab_id = Column(String, ForeignKey("labs.id"), primary_key=True)
    is_visible = Column(Boolean, default=False)
    unlock_order = Column(Integer, nullable=False)

    group = relationship("Group", back_populates="group_labs")
    lab = relationship("Lab", back_populates="group_labs")


class LabSession(Base):
    __tablename__ = "lab_sessions"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    student_id = Column(UUID(as_uuid=True), ForeignKey("students.id"), nullable=False)
    lab_id = Column(String, ForeignKey("labs.id"), nullable=False)
    started_at = Column(DateTime(timezone=True), server_default=func.now())
    last_active_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())
    expires_at = Column(DateTime(timezone=True), nullable=True)
    status = Column(String, default="running")
    container_name = Column(String, nullable=True)
    host_port = Column(Integer, nullable=True)
    runtime_id = Column(String, nullable=True)      # "s-<session id hex>": names every Docker object of the session
    stage = Column(String, nullable=True)           # queued | creating_nodes | control_plane | preparing_questions | ready | failed
    error = Column(Text, nullable=True)             # shown to the learner
    open_question = Column(String, nullable=True)   # v3: the disruptive question injected right now

    # Idle Cleanup Fields
    last_activity_at = Column(DateTime(timezone=True), server_default=func.now())
    auto_stopped = Column(Boolean, default=False)

    __table_args__ = (
        Index("idx_student_status", "student_id", "status"),
    )

    student = relationship("Student", back_populates="sessions")
    lab = relationship("Lab")
    submissions = relationship("Submission", back_populates="session")
    commands = relationship("CommandHistory", back_populates="session", cascade="all, delete-orphan")


class Submission(Base):
    __tablename__ = "submissions"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    session_id = Column(UUID(as_uuid=True), ForeignKey("lab_sessions.id", ondelete="SET NULL"), nullable=True)
    student_id = Column(UUID(as_uuid=True), ForeignKey("students.id"), nullable=False)
    lab_id = Column(String, ForeignKey("labs.id"), nullable=False)
    attempt_number = Column(Integer, nullable=False, default=1)
    submitted_at = Column(DateTime(timezone=True), server_default=func.now())
    passed = Column(Boolean, nullable=False)
    verification_output = Column(Text, nullable=True)
    score = Column(Integer, nullable=False, default=0)
    hints_used = Column(Integer, nullable=False, default=0)
    time_taken_minutes = Column(Integer, nullable=True)
    
    # New Field
    score_breakdown = Column(Text, nullable=True)

    session = relationship("LabSession", back_populates="submissions")
    student = relationship("Student")
    lab = relationship("Lab")


class CommandHistory(Base):
    __tablename__ = "command_history"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    session_id = Column(UUID(as_uuid=True), ForeignKey("lab_sessions.id"), nullable=False)
    command = Column(Text, nullable=False)
    output = Column(Text, nullable=True)
    ran_at = Column(DateTime(timezone=True), server_default=func.now())

    session = relationship("LabSession", back_populates="commands")


class ExamAttempt(Base):
    """A question-by-question run of one lab session (runner, schema v2 and v3).
    It outlives the session: session_id becomes NULL when the session is deleted.

    mode: practice (hints, no timer) | exam (server-side timer, no hints)
    status: active | completed | abandoned (the session was deleted before finish)
    question_ids: JSON list — the participating subset of the lab's questions
    (retry-failed attempts contain only the failed questions).
    """
    __tablename__ = "exam_attempts"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    session_id = Column(UUID(as_uuid=True), ForeignKey("lab_sessions.id", ondelete="SET NULL"), nullable=True)
    student_id = Column(UUID(as_uuid=True), ForeignKey("students.id"), nullable=False)
    lab_id = Column(String, ForeignKey("labs.id"), nullable=False)
    mode = Column(String, default="practice", nullable=False)
    status = Column(String, default="active", nullable=False)
    question_ids = Column(Text, default="[]", nullable=False)
    current_index = Column(Integer, default=0, nullable=False)

    started_at = Column(DateTime(timezone=True), server_default=func.now())
    expires_at = Column(DateTime(timezone=True), nullable=True)
    finished_at = Column(DateTime(timezone=True), nullable=True)
    duration_seconds = Column(Integer, nullable=True)

    pass_mark = Column(Integer, nullable=False, default=70)
    score_total = Column(Integer, nullable=False, default=100)
    score_earned = Column(Integer, default=0)
    passed = Column(Boolean, nullable=True)

    question_states = relationship("QuestionState", back_populates="attempt", cascade="all, delete-orphan")

    __table_args__ = (
        Index("idx_attempts_session_status", "session_id", "status"),
    )


class QuestionState(Base):
    """Persisted per-question state of an attempt (survives refresh/reload)."""
    __tablename__ = "question_states"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    attempt_id = Column(UUID(as_uuid=True), ForeignKey("exam_attempts.id", ondelete="CASCADE"), nullable=False)
    question_id = Column(String, nullable=False)

    status = Column(String, default="unanswered", nullable=False)  # unanswered | passed | failed
    checks_run = Column(Integer, default=0, nullable=False)
    last_passed = Column(Boolean, nullable=True)
    last_output = Column(Text, nullable=True)   # v2: one result line; v3: JSON list of checks
    solution_viewed = Column(Boolean, default=False, nullable=False, server_default="false")
    hints_revealed = Column(Integer, default=0, nullable=False)
    flagged = Column(Boolean, default=False, nullable=False)
    first_passed_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())

    attempt = relationship("ExamAttempt", back_populates="question_states")

    __table_args__ = (
        UniqueConstraint("attempt_id", "question_id", name="uq_attempt_question"),
    )


class XpAward(Base):
    """XP is paid once per key. question_id is "" for a whole-lab award (v2 labs)."""
    __tablename__ = "xp_awards"

    student_id = Column(UUID(as_uuid=True), ForeignKey("students.id", ondelete="CASCADE"), primary_key=True)
    lab_id = Column(String, ForeignKey("labs.id", ondelete="CASCADE"), primary_key=True)
    question_id = Column(String, primary_key=True, default="")
    xp = Column(Integer, nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())


class Mistake(Base):
    """A missed v3 question, due again after 1, 3, then 7 days."""
    __tablename__ = "mistakes"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    student_id = Column(UUID(as_uuid=True), ForeignKey("students.id", ondelete="CASCADE"), nullable=False)
    lab_id = Column(String, ForeignKey("labs.id", ondelete="CASCADE"), nullable=False)
    question_id = Column(String, nullable=False)
    note = Column(Text, nullable=True)
    step = Column(Integer, default=1, nullable=False)   # 1..3
    missed_at = Column(DateTime(timezone=True), nullable=False)
    due_at = Column(DateTime(timezone=True), nullable=False)
    resolved = Column(Boolean, default=False, nullable=False)

    __table_args__ = (
        UniqueConstraint("student_id", "lab_id", "question_id", name="uq_mistake"),
    )


class Course(Base):
    __tablename__ = "courses"

    id = Column(String, primary_key=True)                       # e.g. "cka-8-weeks"
    slug = Column(String, unique=True, nullable=False)
    title = Column(String, nullable=False)
    subtitle = Column(String, nullable=True)
    description = Column(Text, nullable=True)
    author = Column(String, nullable=True)
    published_at = Column(DateTime(timezone=True), nullable=True)
    duration_weeks = Column(Integer, nullable=True)
    hours_per_week = Column(Integer, nullable=True)
    exam_domain = Column(String, nullable=True)                 # "CKA", "Linux" …
    pass_mark = Column(Integer, nullable=True)                  # 66 for CKA
    difficulty = Column(String, default="intermediate")         # beginner/intermediate/advanced
    tags = Column(Text, nullable=True)                          # JSON list
    is_active = Column(Boolean, default=True)
    cover_color = Column(String, nullable=True)                 # CSS gradient token

    weeks = relationship("CourseWeek", back_populates="course",
                         order_by="CourseWeek.week_number",
                         cascade="all, delete-orphan")


class CourseWeek(Base):
    __tablename__ = "course_weeks"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    course_id = Column(String, ForeignKey("courses.id"), nullable=False)
    week_number = Column(Integer, nullable=False)
    title = Column(String, nullable=False)
    dates = Column(String, nullable=True)                       # "Oct 30 – Nov 5"
    focus = Column(Text, nullable=True)
    exam_domain = Column(String, nullable=True)
    gate = Column(Text, nullable=True)                          # pass condition text
    days = Column(Text, nullable=True)                          # JSON: list of day objects

    course = relationship("Course", back_populates="weeks")


class StudentCourseProgress(Base):
    __tablename__ = "student_course_progress"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    student_id = Column(UUID(as_uuid=True), ForeignKey("students.id"), nullable=False)
    course_id = Column(String, ForeignKey("courses.id"), nullable=False)
    week_number = Column(Integer, nullable=False)
    day_index = Column(Integer, nullable=False)                 # 0-based within the week
    tick_read = Column(Boolean, default=False)
    tick_course = Column(Boolean, default=False)
    tick_lab = Column(Boolean, default=False)
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())

    __table_args__ = (
        UniqueConstraint("student_id", "course_id", "week_number", "day_index",
                         name="uq_student_course_day"),
    )


class PlatformSetting(Base):
    """Admin-editable platform configuration (JSON-encoded values, typed defaults
    live in settings_service.py)."""
    __tablename__ = "platform_settings"

    key = Column(String, primary_key=True)
    value = Column(Text, nullable=True)                # JSON-encoded
    updated_by = Column(String, nullable=True)         # admin email
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())


class AdminAuditLog(Base):
    """Append-only trail of privileged actions (settings changes, XP/plan
    edits, environment force-stops, student lifecycle)."""
    __tablename__ = "admin_audit_log"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    actor_email = Column(String, nullable=False)
    action = Column(String, nullable=False)            # "settings.update", "student.points", …
    target = Column(String, nullable=True)             # student id/email, container, key
    detail = Column(Text, nullable=True)               # JSON payload snapshot
    created_at = Column(DateTime(timezone=True), server_default=func.now(), index=True)

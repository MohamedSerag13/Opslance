"""v3: session runtime fields, attempts that outlive sessions, XP ledger, mistakes

Revision ID: d4e8a1c6f203
Revises: b5e2f7a83c41
Create Date: 2026-12-24
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "d4e8a1c6f203"
down_revision = "b5e2f7a83c41"
branch_labels = None
depends_on = None

SESSION_COLUMNS = (("runtime_id", sa.String()), ("stage", sa.String()), ("error", sa.Text()), ("open_question", sa.String()))
ATTEMPT_FK = "exam_attempts_session_id_fkey"


def _owner(name: str, target: str, type_, **kw):
    return sa.Column(name, type_, sa.ForeignKey(target, ondelete="CASCADE"), nullable=False, **kw)


def upgrade() -> None:
    for name, type_ in SESSION_COLUMNS:
        op.add_column("lab_sessions", sa.Column(name, type_, nullable=True))
    op.add_column("question_states", sa.Column("solution_viewed", sa.Boolean(), nullable=False,
                                               server_default=sa.text("false")))

    op.drop_constraint(ATTEMPT_FK, "exam_attempts", type_="foreignkey")
    op.alter_column("exam_attempts", "session_id", nullable=True)
    op.create_foreign_key(ATTEMPT_FK, "exam_attempts", "lab_sessions", ["session_id"], ["id"], ondelete="SET NULL")

    op.create_table(
        "xp_awards",
        _owner("student_id", "students.id", postgresql.UUID(as_uuid=True), primary_key=True),
        _owner("lab_id", "labs.id", sa.String(), primary_key=True),
        sa.Column("question_id", sa.String(), primary_key=True),
        sa.Column("xp", sa.Integer(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    # Labs already passed were already paid.
    op.execute("INSERT INTO xp_awards (student_id, lab_id, question_id, xp) "
               "SELECT student_id, lab_id, '', max(score) FROM submissions WHERE passed GROUP BY student_id, lab_id")

    op.create_table(
        "mistakes",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        _owner("student_id", "students.id", postgresql.UUID(as_uuid=True)),
        _owner("lab_id", "labs.id", sa.String()),
        sa.Column("question_id", sa.String(), nullable=False),
        sa.Column("note", sa.Text(), nullable=True),
        sa.Column("step", sa.Integer(), nullable=False),
        sa.Column("missed_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("due_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("resolved", sa.Boolean(), nullable=False),
        sa.UniqueConstraint("student_id", "lab_id", "question_id", name="uq_mistake"),
    )


def downgrade() -> None:
    op.drop_table("mistakes")
    op.drop_table("xp_awards")

    # The old schema cannot hold an attempt without a session; it deleted them with the session.
    op.execute("DELETE FROM exam_attempts WHERE session_id IS NULL")
    op.drop_constraint(ATTEMPT_FK, "exam_attempts", type_="foreignkey")
    op.alter_column("exam_attempts", "session_id", nullable=False)
    op.create_foreign_key(ATTEMPT_FK, "exam_attempts", "lab_sessions", ["session_id"], ["id"], ondelete="CASCADE")

    op.drop_column("question_states", "solution_viewed")
    for name, _ in reversed(SESSION_COLUMNS):
        op.drop_column("lab_sessions", name)

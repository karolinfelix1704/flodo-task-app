from sqlalchemy import Column, Integer, String, Date, Enum, ForeignKey
from sqlalchemy.orm import relationship
from database import Base
import enum


class TaskStatus(str, enum.Enum):
    todo = "To-Do"
    in_progress = "In Progress"
    done = "Done"


class Task(Base):
    __tablename__ = "tasks"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String, nullable=False)
    description = Column(String, nullable=False, default="")
    due_date = Column(Date, nullable=True)
    status = Column(
        Enum(TaskStatus),
        nullable=False,
        default=TaskStatus.todo
    )
    # Stretch goal: custom drag order (lower = higher in list)
    order_index = Column(Integer, nullable=False, default=0)

    # Self-referential FK: optional "blocked by" another task
    blocked_by_id = Column(
        Integer,
        ForeignKey("tasks.id", ondelete="SET NULL"),
        nullable=True
    )
    blocked_by = relationship(
        "Task",
        remote_side=[id],
        backref="blocking",
        foreign_keys=[blocked_by_id]
    )

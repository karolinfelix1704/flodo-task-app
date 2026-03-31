from pydantic import BaseModel, Field
from datetime import date
from typing import Optional, List
from models import TaskStatus


# ── Shared base ──────────────────────────────────────────────────────────────

class TaskBase(BaseModel):
    title: str = Field(..., min_length=1, max_length=200)
    description: str = Field(default="", max_length=2000)
    due_date: Optional[date] = None
    status: TaskStatus = TaskStatus.todo
    blocked_by_id: Optional[int] = None


# ── Create (input) ────────────────────────────────────────────────────────────

class TaskCreate(TaskBase):
    pass


# ── Update (input) — all fields optional so partial updates work ──────────────

class TaskUpdate(BaseModel):
    title: Optional[str] = Field(None, min_length=1, max_length=200)
    description: Optional[str] = Field(None, max_length=2000)
    due_date: Optional[date] = None
    status: Optional[TaskStatus] = None
    blocked_by_id: Optional[int] = None


# ── Reorder (input) ───────────────────────────────────────────────────────────

class ReorderItem(BaseModel):
    id: int
    order_index: int

class ReorderRequest(BaseModel):
    tasks: List[ReorderItem]


# ── Output (response) ─────────────────────────────────────────────────────────

class TaskOut(TaskBase):
    id: int
    order_index: int

    model_config = {"from_attributes": True}

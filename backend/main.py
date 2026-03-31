import asyncio
from fastapi import FastAPI, Depends, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from sqlalchemy import or_
from typing import Optional, List

import models
import schemas
from database import engine, get_db

# ── App setup ─────────────────────────────────────────────────────────────────

models.Base.metadata.create_all(bind=engine)

app = FastAPI(title="Flodo Task API", version="1.0.0")

# Allow Flutter (any origin during dev — tighten for production)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Helpers ───────────────────────────────────────────────────────────────────

WRITE_DELAY = 2.0  # seconds — simulates real backend latency


def get_task_or_404(task_id: int, db: Session) -> models.Task:
    task = db.query(models.Task).filter(models.Task.id == task_id).first()
    if not task:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Task {task_id} not found"
        )
    return task


# ── Routes ────────────────────────────────────────────────────────────────────

@app.get("/tasks", response_model=List[schemas.TaskOut])
def list_tasks(
    search: Optional[str] = None,
    status_filter: Optional[models.TaskStatus] = None,
    db: Session = Depends(get_db),
):
    """
    Return all tasks ordered by order_index.
    Optionally filter by:
      - search: case-insensitive substring match on title
      - status_filter: one of To-Do | In Progress | Done
    """
    query = db.query(models.Task)

    if search:
        query = query.filter(
            models.Task.title.ilike(f"%{search}%")
        )

    if status_filter:
        query = query.filter(models.Task.status == status_filter)

    return query.order_by(models.Task.order_index).all()


@app.get("/tasks/{task_id}", response_model=schemas.TaskOut)
def get_task(task_id: int, db: Session = Depends(get_db)):
    return get_task_or_404(task_id, db)


@app.post(
    "/tasks",
    response_model=schemas.TaskOut,
    status_code=status.HTTP_201_CREATED,
)
async def create_task(payload: schemas.TaskCreate, db: Session = Depends(get_db)):
    """
    Create a new task.
    Simulates a 2-second backend delay (non-blocking — UI stays responsive).
    """
    # Validate blocked_by_id references a real task
    if payload.blocked_by_id is not None:
        get_task_or_404(payload.blocked_by_id, db)

    await asyncio.sleep(WRITE_DELAY)  # ← 2-second simulated delay

    # Assign next order_index so new tasks go to the bottom
    max_order = db.query(models.Task.order_index).order_by(
        models.Task.order_index.desc()
    ).first()
    next_order = (max_order[0] + 1) if max_order else 0

    task = models.Task(**payload.model_dump(), order_index=next_order)
    db.add(task)
    db.commit()
    db.refresh(task)
    return task


@app.put("/tasks/{task_id}", response_model=schemas.TaskOut)
async def update_task(
    task_id: int,
    payload: schemas.TaskUpdate,
    db: Session = Depends(get_db),
):
    """
    Full/partial update of a task.
    Also simulates the 2-second delay.
    """
    task = get_task_or_404(task_id, db)

    if payload.blocked_by_id is not None:
        if payload.blocked_by_id == task_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="A task cannot block itself"
            )
        get_task_or_404(payload.blocked_by_id, db)

    await asyncio.sleep(WRITE_DELAY)  # ← 2-second simulated delay

    update_data = payload.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(task, field, value)

    db.commit()
    db.refresh(task)
    return task


@app.delete("/tasks/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_task(task_id: int, db: Session = Depends(get_db)):
    """Delete a task. No delay needed for deletes."""
    task = get_task_or_404(task_id, db)
    db.delete(task)
    db.commit()


@app.patch("/tasks/reorder", status_code=status.HTTP_200_OK)
def reorder_tasks(payload: schemas.ReorderRequest, db: Session = Depends(get_db)):
    """
    Stretch goal — Drag-and-drop reorder.
    Accepts a list of {id, order_index} pairs and persists the new order.
    Flutter calls this after the user drops a task in a new position.
    """
    for item in payload.tasks:
        task = db.query(models.Task).filter(models.Task.id == item.id).first()
        if task:
            task.order_index = item.order_index

    db.commit()
    return {"detail": "Order updated"}


# ── Dev entry point ───────────────────────────────────────────────────────────

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)

# Flodo Task Management App

A full-stack Task Management application built with Flutter (frontend) and Python FastAPI (backend), with SQLite as the database.

---

## Track & Stretch Goal

- **Track A** — The Full-Stack Builder (Flutter + Python FastAPI + SQLite)
- **Stretch Goal** — Persistent Drag-and-Drop reordering

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter (Dart) |
| State Management | Riverpod |
| HTTP Client | Dio |
| Draft Persistence | SharedPreferences |
| Backend | Python FastAPI |
| Database | SQLite via SQLAlchemy |
| Validation | Pydantic |

---

## Features

### Core
- Create, Read, Update, and Delete tasks
- Task fields: Title, Description, Due Date, Status, Blocked By
- Blocked tasks are visually greyed out until their blocker is marked Done
- 2-second simulated delay on all Create and Update operations
- Non-blocking loading state with spinner during the delay
- Save button is disabled during the 2-second delay to prevent double submission
- Search tasks by title
- Filter tasks by status: All / To-Do / In Progress / Done
- Draft persistence: if you start typing a new task and navigate away, your text is saved and restored when you reopen the creation screen

### Stretch Goal — Persistent Drag-and-Drop
- Tasks can be dragged and dropped to reorder priority on the main list
- The custom order is saved to the database via `PATCH /tasks/reorder`
- Order persists across app restarts

---

## Project Structure

```
flodo_app/
├── backend/
│   ├── main.py            # FastAPI routes
│   ├── models.py          # SQLAlchemy ORM model
│   ├── schemas.py         # Pydantic request/response schemas
│   ├── database.py        # Database connection setup
│   └── requirements.txt
└── frontend/
    └── lib/
        ├── main.dart
        ├── models/
        │   └── task.dart
        ├── services/
        │   └── api_service.dart
        ├── providers/
        │   └── task_provider.dart
        ├── screens/
        │   ├── task_list_screen.dart
        │   └── task_form_screen.dart
        └── widgets/
            └── task_card.dart
```

---

## Setup Instructions

### Prerequisites

- Python 3.10 or higher
- Flutter SDK 3.x or higher
- Git

---

### Step 1 — Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/flodo-task-app.git
cd flodo-task-app
```

---

### Step 2 — Run the Backend

```bash
cd backend

# Create and activate virtual environment
python -m venv venv

# On Windows:
venv\Scripts\activate

# On Mac/Linux:
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Start the server
python main.py
```

The backend will start at: `http://localhost:8000`

You can view the interactive API docs at: `http://localhost:8000/docs`

The SQLite database file (`flodo.db`) is created automatically on first run.

---

### Step 3 — Run the Flutter Frontend

Open a **new terminal** (keep the backend running in the first one).

```bash
cd frontend

# Install Flutter dependencies
flutter pub get

# Run on Windows desktop
flutter run -d windows

# Or run on Chrome
flutter run -d chrome
```

> **Note:** The app connects to `http://localhost:8000` by default. Make sure the backend is running before launching the Flutter app.

---

### API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/tasks` | List all tasks (supports `?search=` and `?status_filter=`) |
| GET | `/tasks/{id}` | Get a single task |
| POST | `/tasks` | Create a task (2s delay) |
| PUT | `/tasks/{id}` | Update a task (2s delay) |
| DELETE | `/tasks/{id}` | Delete a task |
| PATCH | `/tasks/reorder` | Save drag-and-drop order |

---

## AI Usage Report

This project was built with the assistance of **Claude (Anthropic)**.

### Prompts that gave the most helpful code

1. **Architecture planning prompt:**
   > "I need to build a Flutter + FastAPI task management app with SQLite. The task model needs title, description, due date, status (To-Do/In Progress/Done), and an optional blocked_by field that references another task. Design the full project structure and backend files."

   This gave a clean, well-structured backend with proper SQLAlchemy self-referential foreign key for the `blocked_by` relationship.

2. **State management prompt:**
   > "Use Riverpod for state management. I need a provider that holds the task list, handles CRUD operations, and also persists draft title and description to SharedPreferences so it survives app navigation."

   This produced the `TasksNotifier` and `DraftNotifier` pattern cleanly separated.

3. **Drag-and-drop stretch goal prompt:**
   > "Add persistent drag-and-drop reordering using Flutter's ReorderableListView. When the user drops a task, send a PATCH request to the backend with the new order_index for each task."

   This correctly integrated `ReorderableListView.builder` with optimistic UI updates.

### Example of AI giving incorrect code and how it was fixed

**Problem:** The initial code used `StateProvider` from Riverpod for the search query and status filter state. This caused a build error:
```
Method not found: 'StateProvider'
```

**Reason:** The project installed Riverpod 3.x, which removed `StateProvider` in favour of the `Notifier` pattern.

**Fix:** Replaced `StateProvider` with a proper `NotifierProvider` class:
```dart
// Before (Riverpod 2.x - broke on 3.x):
final searchQueryProvider = StateProvider<String>((ref) => '');

// After (Riverpod 3.x compatible):
final searchQueryProvider = NotifierProvider<SearchNotifier, String>(SearchNotifier.new);
class SearchNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String v) => state = v;
}
```

**Second problem:** `CardTheme` was renamed to `CardThemeData` in newer Flutter versions, causing a type assignment error. Fixed by updating the class name in `main.dart`.

---

## Notes

- The 2-second delay is implemented using `asyncio.sleep(2)` in the FastAPI `POST /tasks` and `PUT /tasks/{id}` endpoints. This is intentionally on the backend to simulate real-world network latency.
- The `blocked_by` relationship uses a self-referential SQLAlchemy foreign key with `ondelete="SET NULL"` so deleting a blocker task does not cascade-delete the tasks it was blocking.
- Draft state is saved on every keystroke using `TextEditingController` listeners, so even a hard navigation away preserves the user's input.

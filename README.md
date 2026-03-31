# WHMS — Woloo Hygiene Management System

A Flutter mobile app for washroom hygiene management. Supervisors assign cleaning tasks with reference photos, janitors complete them and submit proof, and **Claude AI** compares before/after photos to verify cleaning quality.

---

## Features

### Supervisor

- **Dashboard** — live stats (pending, active, completed, needs review), recent activity timeline, janitor status overview
- **All Tasks** — filterable task list by status and priority, create new tasks
- **Create Task** — assign location, type, priority, janitor, deadline, notes, and a reference "clean standard" photo
- **Reviews** — side-by-side photo comparison with AI verdict, approve/reject completions

### Janitor

- **My Tasks** — view assigned tasks, accept/start/complete with one tap
- **Voice Commands** — hands-free task management in Hindi and English ("accept", "shuru", "ho gaya")
- **Completion Flow** — upload completion photo, optional voice note, AI verification with real-time progress
- **Offline Queue** — submissions queue locally when offline, auto-sync when back online

### AI Verification (Claude API)

- Compares reference photo against completion photo using **claude-sonnet-4-5** with vision
- Multi-turn tool calling: `get_location_standards` + `log_compliance_record`
- Returns structured verdict: pass/fail/needs_review with match score, confidence, observations, discrepancies
- Real-time tool call log (terminal-style debug view)
- **Dual mode**: real Claude API when key is set, realistic mock mode without key

### Offline Support

- Detects connectivity changes via `connectivity_plus`
- Animated offline banner with pending count
- Submissions queue to SQLite, sync when online (auto or manual)
- "Simulate Offline" toggle for demo/testing

### Polish

- Fade page transitions (GoRouter + CustomTransitionPage)
- Animated score bars (TweenAnimationBuilder)
- Pulsing green live indicator (AnimatedBuilder)
- Haptic feedback on all task actions
- Pull-to-refresh on task lists
- Overdue deadline indicators (red text + icon)
- Toast notifications (color-coded, auto-dismiss)

---

## Architecture

**No backend. No login. No cloud sync.** All data is local (SQLite). The only network call is to the Anthropic Claude API for image verification.

| Concern           | Choice              |
| ----------------- | ------------------- |
| State management  | Provider            |
| Local DB          | sqflite (SQLite)    |
| HTTP              | `http` package      |
| Camera            | `image_picker`      |
| Image compression | `image` package     |
| Voice/STT         | `speech_to_text`    |
| Env config        | `flutter_dotenv`    |
| Navigation        | GoRouter            |
| Connectivity      | `connectivity_plus` |

---

## Project Structure

```
lib/
├── main.dart                          # App entry, DB init, provider setup
├── app.dart                           # MaterialApp + GoRouter + shell layout
├── theme/
│   └── app_theme.dart                 # Colors, text styles, component themes
├── models/
│   ├── task.dart                      # Task model + enums (status, type, priority)
│   ├── janitor.dart                   # Janitor model
│   ├── submission.dart                # Submission model + SupervisorAction enum
│   ├── verdict.dart                   # AI verdict model + VerdictResult enum
│   └── offline_queue_item.dart        # Offline queue item model
├── providers/
│   ├── task_provider.dart             # TaskNotifier — CRUD, status transitions, filtering
│   ├── role_provider.dart             # Role switcher (supervisor/janitor), janitor selector
│   ├── offline_provider.dart          # Offline queue management, sync logic
│   ├── connectivity_provider.dart     # Online/offline state, simulate toggle
│   └── voice_provider.dart            # STT state management
├── services/
│   ├── database_service.dart          # SQLite operations, seed data
│   ├── claude_service.dart            # Claude API integration, multi-turn tool calling
│   ├── connectivity_service.dart      # Network monitoring wrapper
│   └── voice_service.dart             # Speech-to-text wrapper
├── screens/
│   ├── supervisor/
│   │   ├── dashboard_screen.dart      # Stats, activity, janitor status
│   │   ├── task_list_screen.dart      # Filterable task list
│   │   ├── create_task_screen.dart    # Task creation form
│   │   └── reviews_screen.dart        # AI verdict review + approve/reject
│   ├── janitor/
│   │   ├── my_tasks_screen.dart       # Janitor's assigned tasks + voice button
│   │   └── offline_queue_screen.dart  # Pending sync items
│   ├── completion_screen.dart         # Photo upload + voice note + AI verification
│   └── settings_screen.dart           # API key management
├── widgets/
│   ├── task_card.dart                 # Task list item with status/priority/deadline
│   ├── task_detail_sheet.dart         # Bottom sheet with task info + actions
│   ├── status_badge.dart              # Color-coded status pill
│   ├── priority_tag.dart              # Color-coded priority label
│   ├── photo_box.dart                 # Dashed photo upload container
│   ├── ai_loading_steps.dart          # 5-step animated AI progress
│   ├── verdict_display.dart           # AI verdict results with animated score bars
│   ├── tool_call_log.dart             # Dark terminal-style API log
│   ├── voice_panel.dart               # Voice command UI with transcript
│   └── toast_notification.dart        # Overlay toast notifications
└── utils/
    ├── constants.dart                 # Janitor data, enum labels, seed tasks
    ├── helpers.dart                   # timeAgo, formatDeadline, generateTaskTitle
    ├── mock_data.dart                 # Mock verdicts, tool responses
    ├── photo_utils.dart               # Base64 conversion, MIME detection, compression
    └── task_actions.dart              # Shared task action handler (accept/start/complete/approve/reject)
```

---

## Getting Started

### Prerequisites

- Flutter SDK >= 3.11.3
- iOS Simulator or Android Emulator (or physical device)

### Run

```bash
cd whms_app
flutter pub get
flutter run
```

### API Key (Optional)

The app works without a Claude API key using realistic mock data. To enable real AI verification:

1. Create a `.env` file in the `whms_app/` directory
2. Add your Anthropic API key: `ANTHROPIC_API_KEY=sk-ant-...`
3. Restart the app — completions will now use claude-sonnet-4-5 for real photo comparison

---

## Task Lifecycle

```
Supervisor creates task
        ↓
   [pending] ── Janitor accepts ──→ [accepted]
                                        ↓
                                  Janitor starts
                                        ↓
                                   [inprogress]
                                        ↓
                              Janitor submits photo
                                        ↓
                                 AI verifies (Claude)
                                        ↓
                                   [completed]
                              (pending_review verdict)
                                        ↓
                          Supervisor approves / rejects
                                   ↓           ↓
                              [approved]    [rejected]
```

---

## Seed Data

The app launches with 4 sample tasks and 3 janitors:

| Task                    | Status               | Janitor      |
| ----------------------- | -------------------- | ------------ |
| Clean Washroom B2       | Pending (Urgent)     | Ramesh Kumar |
| Restock Supplies Lobby  | Accepted (High)      | Suresh Patel |
| Inspect Food Court      | In Progress (Medium) | Anjali Singh |
| Deep Clean Entry Gate 1 | Completed (Low)      | Ramesh Kumar |

The completed task includes a full AI verdict (92% confidence, 89% match score) for review demo.

---

## Voice Commands

On the janitor's My Tasks screen, tap the mic button and say:

| Command                                        | Action                          |
| ---------------------------------------------- | ------------------------------- |
| "accept" / "qabool" / "sweekar"                | Accept first pending task       |
| "start" / "shuru" / "kaam shuru"               | Start first accepted task       |
| "complete" / "ho gaya" / "safai ho" / "khatam" | Complete first in-progress task |

Supports Hindi (`hi-IN`) and English (`en-IN`). Falls back to text input if STT is unavailable.

# Task Management App

A sleek and efficient Task Management App built with Flutter to help you stay organized and boost productivity. 

## Features (Core CRUD Functionality)
- **Create**: Add new tasks with titles, descriptions, due dates, and priority levels.
- **Read**: View your list of tasks, filter by completion status, and see detailed information.
- **Update**: Edit existing tasks, change priorities, and mark them as complete/incomplete.
- **Delete**: Remove tasks that are no longer needed.
- **(Stretch Goal)**: Persistent local storage using SQLite (`sqflite`).

## Getting Started

To run this project locally, ensure you have Flutter installed.

1. Clone the repository: `git clone <repository_url>`
2. Navigate to the directory: `cd "task management"`
3. Install dependencies: `flutter pub get`
4. Run the app: `flutter run`

---

## AI Usage Guidelines

This project was built with the assistance of AI tools to accelerate development and adhere to best practices.

### Helpful AI Prompts
Here are a few prompts that provided the most helpful code during development:
1. *"Write a generic Database Helper class in Flutter using `sqflite` with methods for initializing the database, inserting, querying, updating, and deleting rows from a simple 'tasks' table."*
   > **Why it helped:** This gave me a robust, error-free foundation for persistent local storage, saving hours of debugging manual SQL queries.
2. *"Build a customized list tile widget in Flutter that changes color based on the task priority (High = Red, Medium = Orange, Low = Green) and has a trailing checkbox."*
   > **Why it helped:** This instantly provided a clean, visually clear UI component that mapped directly to my Task model.

### AI Challenges & How I Fixed Them
**The Hallucination / Bad Code:**
When asking the AI to implement state management using the `provider` package to sync tasks from SQLite to the UI, the AI provided a deprecated syntax for initializing multiple providers and suggested using `context.watch<TaskProvider>()` directly inside the build method in a way that caused performance issues (unnecessary full widget tree rebuilds).

**The Fix:**
I investigated the `provider` documentation and refactored the code to use `Consumer<TaskProvider>(builder: ...)` to wrap only the specific list views that needed updates. I also updated the `ChangeNotifierProvider` initialization syntax in `main.dart` to adhere to the latest package version guidelines.

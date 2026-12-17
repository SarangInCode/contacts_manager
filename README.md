# Contacts Manager

Offline-first contacts app built with Flutter, using dummyjson.com/users.

## Setup
Flutter version: Flutter 3.41.2 (Dart 3.11.0)

    flutter pub get
    dart run build_runner build
    flutter run

## Tests
    flutter test --coverage

6 tests pass. Data and domain layer line coverage is about 56%.

## Architecture
    presentation (screens, Riverpod providers)
          |
    domain (entities, use cases, repository interface)
          |
    data (repository, drift database, API client, sync engine)

The UI reads contacts only from the local database. API responses are
written to the database, and the screens update through streams.

## Choices
- **Riverpod:** handles both state and dependency injection, and is easy to override in tests.
- **drift:** typed queries, transactions and reactive streams.

## Sync
- Each change updates the contact and the queue in one transaction.
- The queue holds at most one operation per contact.
- It flushes on start, on reconnect and after each change, one run at a time.
- Failures retry after 2, 4, 8 and 16 seconds. After 5 attempts the item is marked failed, with a Retry button.

## Conflict cases
- Create then delete before syncing: both are removed and nothing is sent.
- Create then edit: stays a single create with the latest data.
- Edit then delete: only the delete is sent.
- A refresh never overwrites a locally changed or deleted contact.

## Assumptions and known issues
- DummyJSON does not save changes. App-created contacts have no server ID, so their later edits and deletes stay local.
- A contact edited on this device keeps the local version; server changes to it are ignored.
- Deleting a contact while its create request is in flight does not send a server delete.
- Connectivity means a network is available, not that the internet is reachable.
- Retries run only while the app is open.
- List and search screens call the repository directly; use cases cover save and delete.

## Not done
Dark theme, CI, sorting and golden tests.
# Commit attribution

Before creating each group of feature commits, ask the user to choose the author: Sann Lynn Htun (the user) or phonewinttun-dev. Wait for their choice before committing.

Use the selected person's verified Git name and email. If phonewinttun-dev's identity is not available from repository history, ask for it. Authentication tokens do not determine commit authorship. Do not change global Git identity settings.

Keep SECRETS.md local and ignored by Git. Never stage, commit, print, or copy its credentials into tracked files or commit messages.

## **Required Flutter Coding Standards**

Before changing code, read and follow the coding standards, project structure, and architectural conventions already present in the repository.

- Use **Dart** for all Flutter application code.
- Follow Dart's official style guide and use `dart format` for consistent formatting.
- Keep sound null safety enabled. Do not use unnecessary nullable types or force unwrapping (`!`).
- Prefer clear, simple, readable code over unnecessary abstractions.
- Follow existing naming, file organization, import, formatting, and error-handling conventions.
- Use `PascalCase` for classes, enums, and extensions; `camelCase` for variables, methods, and functions; and `snake_case` for file names.
- Follow the existing state management solution (Provider, Riverpod, Bloc, etc.). Do not introduce another state management library without a clear reason.
- Keep widgets focused and reusable. Extract complex or repeated UI into separate widgets.
- Keep business logic outside UI widgets. Use the project's existing service or ViewModel architecture.
- Keep API calls and external data access inside repositories or dedicated data sources.
- Separate presentation, business logic, and data access responsibilities.
- Avoid placing large amounts of business logic inside `build()` methods.
- Use `const` constructors wherever possible to reduce unnecessary widget rebuild costs.
- Handle asynchronous operations properly using `async`/`await`. Handle loading, success, empty, and error states explicitly.
- Validate untrusted input before processing or sending it to external services.
- Use the project's existing validation approach for forms and user input.
- Define models or DTOs for API requests and responses. Do not expose database or persistence models directly to the UI.
- Handle errors explicitly. Do not silently swallow exceptions or use empty `catch` blocks.
- Dispose of controllers, streams, subscriptions, and other resources when they are no longer needed.
- Keep feature-specific widgets, models, repositories, services, and state management inside their respective feature folders.
- Keep shared components, utilities, themes, and common functionality in shared or core folders only when they are genuinely reused.
- Follow the existing routing and navigation conventions. Avoid introducing a new routing package when the current solution is sufficient.
- Keep UI responsive across different screen sizes. Avoid hardcoded dimensions when flexible layouts are more appropriate.
- Follow the existing design system, including colors, typography, spacing, themes, and component conventions.
- Support both light and dark themes when the project already provides them.
- Write unit tests for business logic, widget tests for UI behavior, and integration tests for critical user flows where appropriate.
- Run `dart format`, `flutter analyze`, and relevant tests before considering a change complete.
- Do not weaken analyzer rules, lint configurations, tests, security checks, or build checks to make a change pass.
- Do not add dependencies when an existing Flutter, Dart, or platform solution is sufficient.
- Never hardcode API keys, passwords, tokens, or other secrets in source code.
- Never log passwords, authentication tokens, API keys, session cookies, or other sensitive information.

**Important:** Always inspect `pubspec.yaml`, `analysis_options.yaml`, the existing folder structure, and relevant feature implementations before making changes. Preserve the repository's established architecture rather than introducing a new architecture unnecessarily.

## **Flutter Testing Standards**

- Add or update focused tests whenever application behavior changes.
- Use **Flutter Test** (`flutter_test`) for widget and unit testing.
- Use integration tests (`integration_test`) for critical end-to-end user flows.
- Test both successful scenarios and important failure paths, including validation errors, API failures, and unexpected states.
- Prefer testing observable behavior over internal implementation details.
- Use clear Arrange, Act, and Assert sections when a test involves multiple steps.
- Keep tests independent, deterministic, and isolated from external services.
- Mock or fake API responses, repositories, and external dependencies when appropriate.
- Follow the existing mocking and testing libraries already used in the repository. Do not introduce additional testing dependencies unnecessarily.
- Test business logic independently from UI widgets.
- For widget tests, verify rendered content, user interactions, navigation, and state changes.
- Test loading, success, empty, and error states for asynchronous UI components.
- Test form validation, user input, and relevant edge cases.
- Test state management behavior, including state transitions and error handling.
- Test repository and service behavior, including API response parsing and exception handling.
- Use `pumpAndSettle()` when appropriate, but avoid relying on it for animations or continuous asynchronous operations that never settle.
- Avoid arbitrary delays (`Future.delayed`) to make tests pass. Use controlled asynchronous operations instead.
- Clean up test resources and dispose of controllers or other resources when necessary.
- Do not make tests pass by weakening assertions, skipping meaningful tests, or changing production behavior solely for testing.
- Do not use real production credentials, API keys, personal information, or production data in tests.
- Do not depend on network availability or external services for unit and widget tests.
- Run relevant tests after making changes and run the full test suite before completing significant changes.
- Ensure `flutter analyze` passes without introducing new warnings or errors.

### **Example: Unit Test**

```
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentRepository', () {
    test('returns a not-found result when the student does not exist', () async {
      // Arrange
      final repository = FakeStudentRepository(
        student: null,
      );

      // Act
      final result = await repository.getById('missing-id');

      // Assert
      expect(result, isNull);
    });
  });
}
```

### **Example: Widget Test**

```
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('displays an error message when login fails', (tester) async {
    // Arrange
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginScreen(),
      ),
    );

    // Act
    await tester.tap(find.byKey(const Key('login-button')));
    await tester.pump();

    // Assert
    expect(find.text('Invalid credentials'), findsOneWidget);
  });
}
```

**Important:** Follow the repository's existing test folder structure and naming conventions. Typically, place tests inside the `test/` directory and use the `_test.dart` suffix. Do not introduce unnecessary test abstractions or mock infrastructure for simple test cases.

# APK naming

When building this Android app, name the APK delivered to the user `HsumChaint.apk`. After a successful build, copy the generated APK to `build/app/outputs/flutter-apk/HsumChaint.apk` and share that named file, rather than `app-release.apk` or `app-debug.apk`.

# Commit messages

Use Conventional Commit messages in the form `type(scope): description`, such as `feat(ui): refine donation cards` or `docs(build): document APK naming`. Keep each task in a separate commit, grouping only changes needed for that task.

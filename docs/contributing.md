# Contributing to GutCheck

Thank you for your interest in contributing to **GutCheck**! This document outlines guidelines to help you contribute effectively and keep the project organized.

---

## How to Contribute

### Reporting Issues

If you find a bug or have a feature request:

- Search existing [issues](https://github.com/eyeMNaughtReal/GutCheck/issues) to avoid duplicates.
- Open a new issue with a clear title and description.
- Include sanitized screenshots or logs if relevant; never include health data or credentials. Security issues must follow [SECURITY.md](../SECURITY.md).

### Suggesting Features

- Please provide a clear explanation of the feature.
- Describe the user benefit and any relevant context.
- Feel free to discuss ideas in issues before starting work.

### Pull Requests (PRs)

- Fork the repository and create a feature branch (`git checkout -b feature-name`).
- Write clear, descriptive commit messages.
- Ensure your code follows Swift style guidelines.
- Include tests when applicable.
- Test your changes thoroughly.
- For current 2.0 work, target `gutcheck-2.0` and do not merge into main/development without owner approval. For other release work, follow [CLAUDE.md](../CLAUDE.md).

### Code Style

- Use Swift 5+ conventions.
- Prefer SwiftUI idioms and MVVM architecture.
- Keep code modular and well-documented.

### Communication

- Be respectful and constructive.
- Use GitHub issues and PR comments for discussions.
- Major design changes should be discussed before implementation.

---

## Getting Started Locally

1. Clone the repo:

```bash
git clone https://github.com/eyeMNaughtReal/GutCheck.git
cd GutCheck
```

2. Open the project in Xcode:

```bash
open GutCheck/GutCheck.xcodeproj
```

3. Check out `gutcheck-2.0` for redesign work. Xcode with an iOS 27+ simulator SDK is required; the current package lockfile has no pins.

4. Add your `Secrets.swift` file with a USDA FoodData Central API key (see setup instructions).

5. Run the preflight and portable tests, then build and run the project using [the validation guide](gutcheck-2.0/VALIDATION.md).

---

## Development Guidelines

### Code Organization
- Follow the MVVM architecture pattern
- Use dependency injection for services
- Keep views focused on UI, move business logic to ViewModels
- Use Services for integrations and infrastructure (SwiftData, HealthKit, etc.)

### Testing
- Write unit tests for ViewModels and Services
- Add UI tests for critical user flows
- Test on both simulator and physical devices
- Ensure LiDAR features work on compatible devices

### Documentation
- Document complex business logic
- Update README when adding major features
- Preserve the automated main-branch CHANGELOG.md and its marker; record unreleased 2.0 work in current documentation.
- Keep architecture documentation current

---

Thank you for contributing to GutCheck!

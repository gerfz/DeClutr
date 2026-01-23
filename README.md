# DeClutr - Photo Decluttering App

Swipe through your photos to declutter - keep, delete, or favorite with simple Tinder-like gestures.

## Features

### Core Functionality
- **Tinder-Style Swipe Interface**: Intuitive photo management with simple gestures
  - Swipe right to keep
  - Swipe left to delete
  - Swipe up to favorite
- **Undo Support**: Made a mistake? Undo your last 10 actions
- **Real-time Statistics**: Track your progress as you declutter
  - Photos reviewed
  - Photos deleted
  - Space freed
  - Favorites count
- **Dark/Light Mode**: Beautiful Material Design 3 themes

### User Experience
- Smooth animations and transitions
- Haptic feedback on interactions
- Progress tracking with visual indicators
- Batch photo loading for optimal performance
- Empty states and error handling

### Privacy First
- 100% local - no cloud storage
- No account required
- No tracking or analytics
- Photos stay on your device
- Only accesses photos with your permission

## Screenshots

(Add screenshots here)

## Getting Started

### Prerequisites
- Flutter SDK (>=3.0.0)
- Android Studio (for Android development)
- Android device or emulator with API level 21+

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd DeClutr
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

### Build for Android

Debug build:
```bash
flutter build apk --debug
```

Release build:
```bash
flutter build apk --release
```

## Permissions

The app requires the following Android permissions:
- `READ_MEDIA_IMAGES` (Android 13+) - To display your photos
- `READ_EXTERNAL_STORAGE` (Android 12 and below) - To access photos
- `WRITE_EXTERNAL_STORAGE` (Android 12 and below) - To delete photos

All permissions are requested at runtime with clear explanations.

## How to Use

1. **First Launch**: Go through the onboarding to understand the gestures
2. **Grant Permission**: Allow photo access when prompted
3. **Start Swiping**:
   - Swipe left (or tap ❌) to delete
   - Swipe right (or tap ✓) to keep
   - Swipe up (or tap ❤️) to favorite
   - Tap ↶ to undo
4. **Track Progress**: View stats anytime from the top bar
5. **Customize**: Access settings for theme and preferences

## Architecture

### Project Structure
```
lib/
├── main.dart
├── core/
│   ├── providers/          # State management
│   │   ├── theme_provider.dart
│   │   ├── auth_provider.dart (onboarding only)
│   │   ├── photo_provider.dart
│   │   └── stats_provider.dart
│   ├── router/
│   │   └── app_router.dart
│   ├── services/
│   │   └── permission_service.dart
│   └── theme/
│       ├── app_colors.dart
│       └── app_theme.dart
└── features/
    ├── onboarding/
    ├── swipe/              # Main photo swipe screen
    ├── stats/              # Statistics screen
    └── settings/           # Settings screen
```

### State Management
- **Provider** pattern for state management
- **PhotoProvider**: Manages photo gallery, swipe actions, undo stack
- **StatsProvider**: Tracks statistics and persists data
- **ThemeProvider**: Manages dark/light mode preference
- **OnboardingProvider**: Tracks onboarding completion

### Dependencies
- `photo_manager` - Photo gallery access
- `permission_handler` - Runtime permissions
- `provider` - State management
- `go_router` - Navigation
- `shared_preferences` - Local data persistence
- `animate_do` - Smooth animations
- `google_fonts` - Typography

## Development

### Running Tests
```bash
flutter test
```

### Code Analysis
```bash
flutter analyze
```

### Format Code
```bash
flutter format .
```

## Roadmap

- [ ] iOS support
- [ ] Album selection
- [ ] Advanced filters (date, size, type)
- [ ] Bulk operations
- [ ] Cloud backup integration (optional)
- [ ] Photo editing features
- [ ] Gallery view of favorites

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Built with Flutter
- Icons from Material Design
- Inspired by modern photo management apps

## Support

For issues, questions, or suggestions, please open an issue on GitHub.

---

Made with ❤️ using Flutter

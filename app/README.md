# DCT Transcriber

🎙️ **Meeting Transcription App with Speaker Diarization**

Flutter application for transcribing meetings with automatic speaker identification, powered by [Jam Server](https://github.com/jamteches/jam-server).

## ✨ Features

- **Audio/Video Transcription** - Transcribe MP3, WAV, MP4, MOV, and more
- **Speaker Diarization** - Automatically identify and separate different speakers
- **Multi-language Support** - Thai, English, Japanese, Chinese
- **File Management** - Upload and manage meeting documents, images, and media
- **Auto WAV Conversion** - Automatically converts video/audio to WAV for optimal transcription
- **Cross-platform** - iOS, Android, Web, Windows, macOS, Linux

## 🛠️ Tech Stack

- **Flutter** - Cross-platform UI framework
- **Jam Server SDK** - Backend integration for auth, storage, AI transcription
- **GoRouter** - Navigation and routing
- **Provider** - State management

## 📁 Project Structure

```
lib/
├── main.dart                           # App entry point
├── core/
│   ├── config.dart                     # App configuration
│   ├── theme.dart                      # Dark theme with speaker colors
│   └── routes.dart                     # GoRouter configuration
├── features/
│   ├── auth/
│   │   └── screens/
│   │       ├── splash_screen.dart      # Launch screen
│   │       └── login_screen.dart       # Email/API Key login
│   ├── home/
│   │   ├── screens/
│   │   │   └── home_screen.dart        # Dashboard
│   │   └── widgets/
│   │       ├── quick_actions_card.dart
│   │       ├── stats_card.dart
│   │       └── recent_meetings_card.dart
│   ├── meetings/
│   │   ├── models/
│   │   │   └── meeting.dart            # Meeting data model
│   │   └── screens/
│   │       ├── meetings_screen.dart    # List all meetings
│   │       ├── meeting_detail_screen.dart
│   │       └── create_meeting_screen.dart
│   ├── files/
│   │   ├── models/
│   │   │   └── attachment.dart         # File attachment model
│   │   └── screens/
│   │       ├── files_screen.dart       # File browser
│   │       └── file_detail_screen.dart
│   ├── transcription/
│   │   ├── models/
│   │   │   └── transcription.dart      # Transcription & segments
│   │   └── screens/
│   │       └── transcription_screen.dart
│   └── settings/
│       └── screens/
│           └── settings_screen.dart
└── services/
    ├── jam_service.dart                # Jam SDK wrapper
    ├── meeting_service.dart            # Meeting CRUD
    ├── file_service.dart               # File upload/download
    └── transcription_service.dart      # Transcription with WAV conversion
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK ^3.10.0
- Jam Server instance

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd app
```

2. Install dependencies:
```bash
flutter pub get
```

3. Configure the API endpoint in `lib/core/config.dart`:
```dart
static const String apiBaseUrl = 'https://api.jamteches.com';
```

4. Run the app:
```bash
# Web
flutter run -d chrome

# Desktop
flutter run -d linux  # or windows/macos

# Mobile (requires device/emulator)
flutter run
```

## 📱 Screens

| Screen | Description |
|--------|-------------|
| **Splash** | App launch with auth check |
| **Login** | Email/Password or API Key authentication |
| **Home** | Dashboard with stats and quick actions |
| **Meetings** | List, search, filter meetings |
| **Create Meeting** | Upload audio/video for transcription |
| **Meeting Detail** | View transcription, attachments, details |
| **Transcription** | Full-screen transcript viewer with audio player |
| **Files** | Browse and manage all uploaded files |
| **Settings** | Language, storage, appearance settings |

## 🎨 Theme

The app uses a dark theme with:
- Primary: Indigo (#6366F1)
- Secondary: Emerald (#10B981)
- Speaker colors: 8 distinct colors for diarization

## 📦 Dependencies

- `jam_server_sdk` - Jam Server Flutter SDK
- `go_router` - Navigation
- `provider` - State management
- `google_fonts` - Typography
- `flutter_animate` - Animations
- `file_picker` - File selection
- `just_audio` - Audio playback
- `video_player` - Video playback
- `record` - Audio recording

## 🔧 Jam SDK Integration

The app uses the Jam Server SDK for:

```dart
// Authentication
await jam.projectAuth(projectId).login(email: 'user@email.com', password: '***');

// Transcription
await jam.transcription.transcribeAsync(
  filePath,
  projectId: projectId,
  language: 'th',
  diarize: true,
);

// File Storage
await jam.storage.upload(filePath, projectId: projectId);

// Media Conversion
await jam.media.convertAudio(filePath, outputFormat: 'wav');
```

## 📄 License

MIT License

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

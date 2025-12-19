# Changelog

All notable changes to the Jam Server Flutter SDK will be documented in this file.

## [2.3.0] - 2025-12-16

### Added
- **`transcribeByUrl()` method**: Transcribe from file URL or storage path without re-uploading
  - Perfect for files already uploaded via chunked upload
  - Supports both sync and async transcription
  - Example:
    ```dart
    final transcript = await jam.transcription.transcribeByUrl(
      projectId: 'my-project',
      fileUrl: '/storage/project_id/file.wav',
      language: 'th',
      async: true,  // Use async for large files
    );
    ```

### Backend Changes
- New endpoint: `POST /api/ai/transcribe-url`
  - Accepts `file_url` or `storage_path`
  - Server reads file from storage and sends to AI service
  - No need to re-upload large files for transcription

## [2.2.2] - 2025-12-16

### Fixed
- **Flutter Web Chunked Upload (Critical Fix)**: Fixed `ClientException: Failed to fetch` error
  - Changed default upload method from raw binary to **multipart form-data**
  - Flutter Web's `http` package cannot reliably send raw binary via XMLHttpRequest
  - Now uses `multipart/form-data` with `chunk` field name
  - Backend updated to accept both raw binary and multipart uploads

### Changed
- **`uploadChunk()` method**: Added `useMultipart` parameter (default: `true`)
  - `useMultipart: true` (default) - Uses multipart/form-data (Flutter Web compatible)
  - `useMultipart: false, usePost: true` - Uses POST with raw binary
  - `useMultipart: false, usePost: false` - Uses PUT with raw binary

## [2.2.1] - 2025-12-16

### Fixed
- **Flutter Web Chunked Upload**: Fixed chunked upload not working on Flutter Web
  - Changed chunk upload from PUT to POST method (default)
  - Added `postBytes()` method in `JamClient` for Flutter Web compatibility
  - PUT + binary data has CORS/XMLHttpRequest issues on web browsers
  - Backend now accepts both PUT and POST for `/api/upload/{id}/chunk/{i}`

### Added
- **`postBytes()` method**: New method in `JamClient` for uploading binary data via POST
- **`usePost` parameter**: Optional parameter in `uploadChunk()` to choose POST (default) or PUT

## [2.2.0] - 2025-12-15

### Added
- **Project Password Reset Pages**: Dedicated web pages for project users to reset passwords
  - `/project-forgot-password.html?project_id=xxx`
  - `/project-reset-password.html?project_id=xxx`
- **URL Helpers**: New properties in `ProjectAuthService`:
  - `forgotPasswordUrl` - Get URL for forgot password page
  - `resetPasswordUrl` - Get URL for reset password page  
  - `authBaseUrl` - Get base URL for auth API
- **Improved Email**: Password reset emails now include reset link with correct project page

### Fixed
- Project user password reset now correctly resets project users (not server admins)

## [2.1.0] - 2025-12-15

### Added
- **API Key Auto-Project Context**: When using API Key, project_id is automatically detected - no need to specify!
- **X-Project-ID Header Support**: Optionally override project context via header
- **Brute Force Protection**: Server now protects against login brute force attacks
- **Project Settings Service**: Full management of project configuration
- **Token Revocation**: Logout now properly revokes tokens

### Improved
- Enhanced `JamClient` with automatic project context from API Key
- Better error messages for missing project_id
- All handlers now support flexible project ID resolution (context > header > query > body)

## [2.0.0] - 2025-12-10

### Added
- **Chunked Upload Service**: Upload large files (> 100MB) with progress tracking
- **Project Authentication**: Multi-tenant user authentication per project
- **Project Settings**: Configure registration, permissions, email domains per project

### Breaking Changes
- `projectId` is now required for most operations

## [1.5.0] - 2025-12-05

### Added
- **Real-time Service**: WebSocket-based live updates
- **AI Service**: Chat and knowledge base integration
- **Transcription Service**: Audio/video transcription

## [1.0.0] - 2025-11-30

### Initial Release
- Authentication (login, register, logout)
- Database operations (CRUD)
- Storage operations (upload, download, delete)
- Project management
- Admin operations

---

For full documentation, see [README.md](README.md)

# Payroll PT Tinta Inspirasi Indonesia

Flutter mobile application for payroll and attendance.

## Supabase

The Supabase Flutter client is initialized before the application starts. Its
project URL and publishable key are configured in `lib/supabase_config.dart`.
Use the client elsewhere in the app with:

```dart
final supabase = Supabase.instance.client;
```

The publishable key is intended for use in client applications. Never include a
Supabase secret or `service_role` key in the app. Configure Row Level Security
(RLS) policies for database tables and storage before exposing data to users.
The login page uses Supabase email/password authentication and password reset.
Self-registration and Google login are not enabled until their Supabase
policies/providers are configured.

## Run

```sh
flutter pub get
flutter run
```

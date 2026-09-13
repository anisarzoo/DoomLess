# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Keep DoomLess Method Channels and Accessibility Service
-keep class com.doomless.app.doomless.SunsetAccessibilityService { *; }
-keep class com.doomless.app.doomless.MainActivity { *; }

# Drift / SQLite
-keep class org.sqlite.** { *; }
-keepclassmembers class * extends androidx.room.RoomDatabase { *; }
-dontwarn org.sqlite.**

# Desugaring and Kotlin
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-dontwarn java.lang.invoke.**
-dontwarn com.google.android.play.core.**


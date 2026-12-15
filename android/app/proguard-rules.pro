-keep class io.flutter.** { *; }
-dontwarn io.flutter.**
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-dontwarn com.google.android.play.core.**
-keepclassmembers enum * { *; }

# --- Release launch crash fix (1.0.0+2, reproduced on emulator) ----------
# FATAL EXCEPTION: Unable to get provider androidx.startup.InitializationProvider:
#   Failed to create an instance of androidx.work.impl.WorkDatabase
# WorkManager (pulled in transitively) initialises from androidx.startup
# before any Dart code runs, and Room creates WorkDatabase_Impl by
# reflection from the database class name. R8 full mode renamed/removed
# that generated class, so every release build died at process start while
# debug builds (no R8) ran fine. Keep the Room/WorkManager/Startup surface
# that is reached reflectively, by name, or from the manifest.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep @androidx.room.Database class * { *; }
-keep @androidx.room.Entity class * { *; }
-keep class androidx.room.** { *; }
-keep class androidx.work.** { *; }
-keep class androidx.startup.** { *; }
-dontwarn androidx.room.paging.**

# Gson (flutter_local_notifications serialises notification details with it;
# generic signatures and TypeToken subclasses are read reflectively).
-keep class sun.misc.Unsafe { *; }
-keep class com.google.gson.** { *; }
-keep class * extends com.google.gson.reflect.TypeToken { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# RevenueCat: the purchases SDK maps store models reflectively and its
# Android library is reached through the Flutter plugin registrant.
-keep class com.revenuecat.** { *; }
-dontwarn com.revenuecat.**

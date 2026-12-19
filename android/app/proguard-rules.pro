# WorkManager (pulled in by the Google Mobile Ads SDK) creates its Room
# database by reflection; R8 would otherwise strip the generated class.
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.work.impl.** { *; }
-dontwarn androidx.work.**

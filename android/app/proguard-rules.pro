# Keep the no-arg constructor of all RoomDatabase subclasses,
# required for WorkManager's reflective initialization.
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}
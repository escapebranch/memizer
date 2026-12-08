# Keep the no-arg constructor of all RoomDatabase subclasses,
# required for WorkManager's reflective initialization.
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}

# ML Kit text recognizer - suppress missing-class warnings
# (optional language modules we don't use; latin is the default)
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Keep the no-arg constructors of ML Kit's component registrars.
# These are only invoked reflectively by MlKitInitProvider and are
# stripped by R8 otherwise, breaking text recognition in release.
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}
-keep class com.google.mlkit.**Registrar {
    <init>();
}
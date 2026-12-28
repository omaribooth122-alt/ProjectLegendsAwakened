# ProGuard / R8 Keep Rules for PROJECT: LEGENDS AWAKENED (Godot 4.8 Mobile)
-keep class org.godotengine.godot.** { *; }
-keep class com.dawnbreaker.legendsawakened.** { *; }
-keepclasseswithmembernames class * {
    native <methods>;
}
-dontwarn org.godotengine.godot.**
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

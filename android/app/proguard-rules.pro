# ML Kit can also read these alphabets, but we only use the Latin one. Without
# these lines the release build stops, because it cannot find their files.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# The release build removes code that looks unused, to make the app smaller. It
# cannot see that ML Kit starts these classes by their name. Without these lines
# the app builds, but it cannot read any photo.
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }

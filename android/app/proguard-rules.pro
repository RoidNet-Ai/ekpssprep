-keep class io.flutter.** { *; }
-dontwarn io.flutter.**
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
-keep class com.android.billingclient.** { *; }
-dontwarn com.android.billingclient.**
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**
-keep class com.google.android.ump.** { *; }
-dontwarn com.google.android.ump.**
-keepclassmembers enum * { *; }

# WorkManager + Room: WorkDatabase_Impl is instantiated via reflection
# (stripped by R8 otherwise; AdMob SDK pulls in androidx.work).
-keep class androidx.work.** { *; }
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keepclasseswithmembernames class * { @androidx.room.* <methods>; }
-dontwarn androidx.work.**
-dontwarn androidx.room.**

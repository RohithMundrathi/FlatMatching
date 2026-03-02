##──── Flutter engine ──────────────────────────────────────────────────────────
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-dontwarn io.flutter.**

##──── Supabase / Ktor networking ─────────────────────────────────────────────
-keep class io.github.jan.supabase.** { *; }
-keep class io.ktor.** { *; }
-dontwarn io.ktor.**
-keep class kotlinx.** { *; }
-dontwarn kotlinx.**

##──── PDF / Printing ─────────────────────────────────────────────────────────
-keep class com.ekino.library.** { *; }
-keep class com.hp.pps.** { *; }
-dontwarn com.pnfsoftware.**

##──── URL launcher ───────────────────────────────────────────────────────────
-keep class androidx.browser.** { *; }

##──── Google Play Core (required by some Flutter plugins) ────────────────────
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

##──── General Android / Kotlin safe-keeps ───────────────────────────────────
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception
-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**

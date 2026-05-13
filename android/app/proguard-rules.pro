# Flutter / R8 — release minification
# ------------------------------------------------------------------------------
# Zoho Desk ASAP SDK references optional Zoho "platform binder" / UI types that are
# not shipped with the ASAP artifact. R8 reports them as missing classes; telling R8
# to ignore those packages is the standard fix (see also build output missing_rules.txt).
-dontwarn com.zoho.desk.platform.**

# LiveChat / SalesIQ modules may reference @Parcelize without the annotation on the app classpath.
-dontwarn kotlinx.parcelize.**

# Please add these rules to your existing keep rules in order to suppress warnings.
# This is generated automatically by the Android Gradle plugin.
-dontwarn org.slf4j.impl.StaticLoggerBinder
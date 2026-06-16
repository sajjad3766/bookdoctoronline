# Proguard/R8 rules for flutter_stripe and other dependencies

# Ignore Stripe Push Provisioning missing classes
-dontwarn com.stripe.android.pushProvisioning.**

# Ignore Kotlin/kotlinx-related warnings if any
-dontwarn kotlinx.parcelize.Parceler$DefaultImpls
-dontwarn kotlinx.parcelize.Parceler
-dontwarn kotlinx.**

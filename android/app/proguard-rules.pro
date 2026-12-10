-keep class **.zego.** { *; }
-keep class **.**.zego_zpns.** { *; }
 
# Optional vendor push SDKs referenced by Zego ZPNs.
# These providers are not bundled in this app; suppress optional references.
-dontwarn com.heytap.msp.push.**
-dontwarn com.huawei.hms.**
-dontwarn com.vivo.push.**
-dontwarn com.xiaomi.mipush.**

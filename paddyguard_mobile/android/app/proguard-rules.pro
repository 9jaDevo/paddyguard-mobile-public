# Release builds shrink code with R8. Keep TensorFlow Lite / LiteRT classes,
# which are reached from native code, and ignore the optional GPU delegate
# classes that tflite_flutter references but does not ship.
-keep class org.tensorflow.** { *; }
-dontwarn org.tensorflow.**
-keep class com.google.ai.edge.litert.** { *; }
-dontwarn com.google.ai.edge.litert.**

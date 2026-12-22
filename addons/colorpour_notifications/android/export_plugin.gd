extends EditorExportPlugin
## Wires the ColorPourNotifications AAR + Firebase dependencies into Android
## exports. Requires "Use Gradle Build" on the preset (same constraint as the
## Poing AdMob plugin: the AAR is merged by Gradle, not by the prebuilt APK
## exporter).

const LIB_PATH := "res://addons/colorpour_notifications/android/bin/libs/colorpour-notifications.aar"

const DEPENDENCIES: Array[String] = [
	"com.google.firebase:firebase-messaging:24.1.1",
	"androidx.core:core-ktx:1.13.1",
]


func _get_name() -> String:
	return "ColorPourNotifications"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	if not features.has("android"):
		return
	if not get_option("gradle_build/use_gradle_build"):
		push_error(
			"ColorPourNotifications: 'Use Gradle Build' must be enabled in the "
			+ "Android export preset (see Android Release AAB / Android Debug)."
		)


func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	if not FileAccess.file_exists(LIB_PATH):
		push_error("ColorPourNotifications: AAR not found at " + LIB_PATH)
		return PackedStringArray()
	return PackedStringArray([LIB_PATH])


func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return PackedStringArray(DEPENDENCIES)

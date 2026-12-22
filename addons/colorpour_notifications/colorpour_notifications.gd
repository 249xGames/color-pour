@tool
extends EditorPlugin
## Editor side of the ColorPourNotifications plugin: registers the Android
## export plugin that bundles the FCM AAR. Runtime behavior lives in the
## NotificationsManager autoload; no editor UI is needed here.

const ExportPlugin := preload("res://addons/colorpour_notifications/android/export_plugin.gd")

var _export_plugin: EditorExportPlugin


func _enter_tree() -> void:
	_export_plugin = ExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_export_plugin)

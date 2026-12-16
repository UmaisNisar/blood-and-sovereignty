class_name AlertGlyph
extends Label
## The guard's alert above its head (M8 plan D12; Art Bible §9 "alert states use an icon or word as well as a
## colour"): nothing when unaware, "?" in Candle 4 when suspicious, "!" in Crimson 5 when alarmed; M14 G8: "??" in
## Candle 3 while investigating (a different shape, not only a different colour). Placeholder
## pixel font with anti-aliasing off (PixelUi), until a licensed pixel font is chosen.

const GLYPHS: Dictionary[GuardAlert.Alert, String] = {
	GuardAlert.Alert.UNAWARE: "",
	GuardAlert.Alert.SUSPICIOUS: "?",
	GuardAlert.Alert.ALARMED: "!",
	GuardAlert.Alert.INVESTIGATING: "??",
}
const COLOURS: Dictionary[GuardAlert.Alert, Color] = {
	GuardAlert.Alert.UNAWARE: Color("#F0A033"),
	GuardAlert.Alert.SUSPICIOUS: Color("#F0A033"),
	GuardAlert.Alert.ALARMED: Color("#E04A5A"),
	GuardAlert.Alert.INVESTIGATING: Color("#C9741F"),
}


func _ready() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_alert(GuardAlert.Alert.UNAWARE)


func show_alert(alert: GuardAlert.Alert) -> void:
	PixelUi.style_label(self, COLOURS[alert])
	text = GLYPHS[alert]

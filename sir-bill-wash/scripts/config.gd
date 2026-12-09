class_name GameConfig
extends RefCounted
## Central tuning + business settings. Edit this file first.

# ---- Business / lead capture -------------------------------------------------
const BUSINESS_NAME := "Sir William's Power Washing"
const WEBSITE_URL := "https://sirwilliamspowerwashing.com/"
## Paste your Make / Zapier / Formspree / Google Apps Script URL here.
## Leave empty to test: leads are logged (web) or saved to user://leads.csv (desktop).
const LEAD_WEBHOOK_URL := ""
## true = fire-and-forget POST (works with Zapier, Make, Apps Script). false = require a CORS-friendly 2xx reply.
const LEAD_NO_CORS := true
const CONSENT_TEXT := "I agree that Sir William's Power Washing may email me about my free estimate."

# ---- Gameplay tuning ---------------------------------------------------------
const GAME_TIME := 60.0
const WIN_THRESHOLD := 0.94     # fraction of dirt that must be cleaned to win
const SPRAY_RATE := 2.8         # mask accumulation per second at brush centre (higher = easier)
const BRUSH_RADIUS := 15.0      # in mask cells (x4 for screen pixels)
const SPRAY_ON_DRAG := false    # true = dragging on the wall also sprays (no WASH button needed)

# ---- Layout (1080 x 1920 portrait) ------------------------------------------
const VIEW := Vector2(1080, 1920)
const WALL_SIZE := Vector2(1080, 1620)
const WALL_RECT := Rect2(0, 150, 1080, 1620)
const MASK_SCALE := 4.0
const MASK_W := 270
const MASK_H := 405
const BILL_POS := Vector2(642, 1241)
const BILL_SCALE := 0.46
const BUTTON_CENTER := Vector2(540, 1770)
const BUTTON_SIZE := 300.0

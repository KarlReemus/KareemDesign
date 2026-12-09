extends Node
## Fires events to the host page (autoload "Analytics").
## Host page can listen:  window.addEventListener('message', e => { if (e.data?.source === 'sir-bill-game') ... })
## It also pushes to window.dataLayer (GTM) and calls gtag() when present.

func track(event: String, params: Dictionary = {}) -> void:
	print("[analytics] ", event, " ", params)
	if not OS.has_feature("web"):
		return
	var payload := {"source": "sir-bill-game", "event": event, "params": params}
	var js := "(function(){var p=" + JSON.stringify(payload) + ";try{" \
		+ "if(window.dataLayer){window.dataLayer.push(Object.assign({event:'sirbill_'+p.event},p.params));}" \
		+ "if(window.gtag){window.gtag('event','sirbill_'+p.event,p.params);}" \
		+ "if(window.parent&&window.parent!==window){window.parent.postMessage(p,'*');}" \
		+ "}catch(e){}})();"
	JavaScriptBridge.eval(js, true)

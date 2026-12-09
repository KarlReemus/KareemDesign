class_name WebForm
extends RefCounted
## HTML overlay injected on web builds (no custom export shell needed).

const JS := """
window.sirBillShowForm = function(o){
  var old = document.getElementById('sb-overlay'); if (old) { old.remove(); }
  function esc(s){ return String(s == null ? '' : s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;'); }
  var ov = document.createElement('div'); ov.id = 'sb-overlay';
  ov.style.cssText = 'position:fixed;top:0;left:0;right:0;bottom:0;z-index:99999;background:rgba(5,15,28,.84);display:flex;align-items:center;justify-content:center;padding:16px;font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;overflow:auto;';
  var card = document.createElement('div');
  card.style.cssText = 'background:#fff;color:#091F32;border-radius:18px;max-width:420px;width:100%;padding:24px 22px;box-shadow:0 20px 60px rgba(0,0,0,.5);text-align:center;';
  card.innerHTML = '<div style=\\'font-size:12px;letter-spacing:.14em;font-weight:700;color:#3F6B94\\'>' + esc(o.business) + '</div>'
    + '<h2 style=\\'margin:6px 0;font-size:25px;line-height:1.15\\'>Claim your FREE estimate</h2>'
    + '<p style=\\'margin:0 0 14px;color:#41566b;font-size:15px\\'>Enter your email and Sir Bill will be in touch.</p>'
    + '<input id=\\'sb-email\\' type=\\'email\\' inputmode=\\'email\\' autocomplete=\\'email\\' placeholder=\\'you@example.com\\' style=\\'width:100%;box-sizing:border-box;font-size:18px;padding:13px 14px;border:2px solid #b9c7d6;border-radius:12px;outline:none\\'>'
    + '<label style=\\'display:flex;gap:8px;align-items:flex-start;text-align:left;margin:12px 0;font-size:12.5px;color:#41566b\\'><input id=\\'sb-consent\\' type=\\'checkbox\\' style=\\'margin-top:2px;width:18px;height:18px\\'><span>' + esc(o.consent) + '</span></label>'
    + '<div id=\\'sb-msg\\' style=\\'min-height:18px;font-size:13px;color:#b3261e;margin-bottom:6px\\'></div>'
    + '<button id=\\'sb-go\\' style=\\'width:100%;font-size:18px;font-weight:800;padding:14px;border:0;border-radius:12px;background:#2f7fd6;color:#fff;cursor:pointer\\'>Send my free estimate request</button>'
    + '<button id=\\'sb-skip\\' style=\\'margin-top:10px;background:none;border:0;color:#6b7f93;font-size:13px;cursor:pointer;text-decoration:underline\\'>Not now</button>';
  ov.appendChild(card);
  function done(status, email){ ov.remove(); if (window.sirBillOnResult) { window.sirBillOnResult(status, email || ''); } }
  document.body.appendChild(ov);
  document.getElementById('sb-skip').onclick = function(){ done('cancel', ''); };
  document.getElementById('sb-go').onclick = function(){
    var em = document.getElementById('sb-email').value.trim();
    var msg = document.getElementById('sb-msg');
    var at = em.indexOf('@'); var dot = em.lastIndexOf('.');
    if (!(at > 0 && dot > at + 1 && dot < em.length - 2 && em.indexOf(' ') < 0)) { msg.textContent = 'Please enter a valid email address.'; return; }
    if (!document.getElementById('sb-consent').checked) { msg.textContent = 'Please tick the box so we can contact you.'; return; }
    var btn = this; btn.disabled = true; btn.textContent = 'Sending...';
    var payload = Object.assign({email: em, consent: true, source: 'sir-bill-power-wash-game', page: location.href, referrer: document.referrer, ts: new Date().toISOString()}, o.meta || {});
    if (!o.webhook) { console.log('[sir-bill] lead (no webhook configured):', payload); done('ok', em); return; }
    var opts = {method: 'POST', headers: {'Content-Type': 'text/plain;charset=UTF-8'}, body: JSON.stringify(payload)};
    if (o.noCors) { opts.mode = 'no-cors'; }
    fetch(o.webhook, opts).then(function(r){
      if (o.noCors || r.ok) { done('ok', em); } else { throw new Error('bad status'); }
    }).catch(function(e){
      btn.disabled = false; btn.textContent = 'Send my free estimate request'; msg.textContent = 'Could not send. Please try again.';
    });
  };
  setTimeout(function(){ var i = document.getElementById('sb-email'); if (i) { i.focus(); } }, 60);
};
"""

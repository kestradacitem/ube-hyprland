#!/usr/bin/env python3
"""kb-greeter: login screen that looks like the hyprlock lock screen (2026-10-05).

Pure OLED black, the time, a password box for user kb, and a session picker. Talks to greetd
($GREETD_SOCK) and starts the chosen session. Runs inside cage (greetd default_session).
Installed copy: /usr/local/share/kb-greeter/greeter.py (the greeter user can't read /home/kb);
edit ~/.local/share/kb-greeter/greeter.py and copy it over.

Session pick (2026-12-22, added COSMIC): Tab / Down / Up, or click the names, cycles the session;
the choice is remembered in /var/lib/kb-greeter/session (writable by the greeter user).

Test without greetd: KB_GREETER_TEST=1 python3 greeter.py  (any password "ok" logs in, anything else fails).
"""
import json, os, socket, struct, threading, time
import gi
gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gdk, GLib, Gio

USER = "kb"
# (name, start command, session env)
SESSIONS = [
    ("Hyprland", ["/usr/bin/start-hyprland"],
     ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland", "XDG_SESSION_DESKTOP=Hyprland"]),
    ("COSMIC", ["/usr/bin/start-cosmic"],
     ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=COSMIC", "XDG_SESSION_DESKTOP=cosmic"]),
]
STATE_FILE = "/var/lib/kb-greeter/session"   # remembers the last session (greeter user must be able to write it)
RED, RED_FAIL = "#5345ae", "#8b7ee0"   # Viber purple outline (was red); fail = lighter purple
TEST = os.environ.get("KB_GREETER_TEST") == "1"


def load_session_index():
    try:
        name = open(STATE_FILE).read().strip()
        for i, s in enumerate(SESSIONS):
            if s[0] == name:
                return i
    except Exception:
        pass
    return 0


def save_session(name):
    try:
        os.makedirs(os.path.dirname(STATE_FILE), exist_ok=True)
        with open(STATE_FILE, "w") as f:
            f.write(name)
    except Exception:
        pass


class Greetd:
    """Minimal greetd IPC client: 4-byte native-endian length + JSON."""
    def __init__(self):
        self.s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.s.connect(os.environ["GREETD_SOCK"])

    def req(self, msg):
        data = json.dumps(msg).encode()
        self.s.sendall(struct.pack("=I", len(data)) + data)
        n = struct.unpack("=I", self._read(4))[0]
        return json.loads(self._read(n))

    def _read(self, n):
        b = b""
        while len(b) < n:
            c = self.s.recv(n - len(b))
            if not c: raise ConnectionError("greetd closed the socket")
            b += c
        return b


def login(password, idx):
    """Returns None on success (session started), else an error text."""
    name, cmd, env = SESSIONS[idx]
    if TEST:
        time.sleep(0.5)
        return None if password == "ok" else "Wrong password"
    g = Greetd()
    r = g.req({"type": "create_session", "username": USER})
    while r.get("type") == "auth_message":
        kind = r.get("auth_message_type")
        resp = password if kind in ("secret", "visible") else None
        r = g.req({"type": "post_auth_message_response", "response": resp})
    if r.get("type") != "success":
        g.req({"type": "cancel_session"})
        return "Wrong password" if r.get("error_type") == "auth_error" else (r.get("description") or "Login failed")
    r = g.req({"type": "start_session", "cmd": cmd, "env": env})
    if r.get("type") != "success":
        return r.get("description") or f"Could not start {name}"
    save_session(name)
    return None


def main():
    app = Gtk.Application(application_id="ph.kb.greeter", flags=Gio.ApplicationFlags.NON_UNIQUE)

    def activate(a):
        win = Gtk.Window(application=a, title="kb-greeter")
        # cage runs at scale 1 on the 2880x1800 panel: size everything for a 1920-px-wide logical screen
        mon = Gdk.Display.get_default().get_monitors().get_item(0)
        k = max(mon.get_geometry().width / 1920, 1.0) if mon else 1.0
        css = f"""
        window, window.background {{ background: #000; }}
        .clock {{ color: #fff; font-size: {int(64 * k)}px; font-weight: 600; }}
        entry.pw, passwordentry.pw {{
            min-width: {int(240 * k)}px; min-height: {int(36 * k)}px; padding: 0 {int(14 * k)}px;
            background: #000; color: #fff; caret-color: #fff; font-size: {int(15 * k)}px;
            border: {max(int(3 * k), 2)}px solid {RED}; border-radius: 999px; box-shadow: none; outline: none;
        }}
        passwordentry.pw text {{ background: transparent; color: #fff; }}
        passwordentry.pw text placeholder {{ color: #8a8a8a; font-style: italic; }}
        passwordentry.pw.fail {{ border-color: {RED_FAIL}; }}
        passwordentry.pw image {{ color: #555; }}
        .session {{ font-size: {int(13 * k)}px; }}
        """
        prov = Gtk.CssProvider(); prov.load_from_data(css.encode(), -1)
        Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), prov, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

        sess = {"idx": load_session_index()}

        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=int(40 * k), halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER)
        clock = Gtk.Label(css_classes=["clock"])
        pw = Gtk.PasswordEntry(css_classes=["pw"], placeholder_text="Password", show_peek_icon=False, halign=Gtk.Align.CENTER)
        pw.set_property("placeholder-text", "Password")
        pw.set_alignment(0.5)                       # text/dots centred, like hyprlock
        session_lbl = Gtk.Label(css_classes=["session"])
        box.append(clock); box.append(pw); box.append(session_lbl)
        win.set_child(box)

        def update_session_lbl():
            parts = []
            for i, s in enumerate(SESSIONS):
                name = GLib.markup_escape_text(s[0])
                if i == sess["idx"]:
                    parts.append(f"<span foreground='#ffffff' weight='bold'>\u25cf {name}</span>")
                else:
                    parts.append(f"<span foreground='#5a5a5a'>\u25cb {name}</span>")
            session_lbl.set_markup("     ".join(parts))
        update_session_lbl()

        def tick():
            clock.set_label(time.strftime("%H:%M")); return True
        tick(); GLib.timeout_add_seconds(1, tick)

        busy = {"on": False}
        def done(err):
            busy["on"] = False; pw.set_sensitive(True)
            if err is None:
                a.quit(); return False
            pw.set_text(""); pw.add_css_class("fail"); pw.set_property("placeholder-text", err); pw.grab_focus()
            def reset():
                pw.remove_css_class("fail"); pw.set_property("placeholder-text", "Password"); return False
            GLib.timeout_add(2500, reset)
            return False

        def submit(*_):
            text = pw.get_text()
            if busy["on"] or not text: return     # empty Enter is not a failed attempt (like ignore_empty_input)
            busy["on"] = True; pw.set_sensitive(False)
            idx = sess["idx"]
            def work():
                try: err = login(text, idx)
                except Exception as e: err = f"Login error: {e}"
                GLib.idle_add(done, err)
            threading.Thread(target=work, daemon=True).start()
        pw.connect("activate", submit)

        def cycle(delta):
            sess["idx"] = (sess["idx"] + delta) % len(SESSIONS)
            update_session_lbl()

        # Tab / Down cycle forward, Up cycles back; captured before the entry so Tab doesn't move focus
        keys = Gtk.EventControllerKey()
        keys.set_propagation_phase(Gtk.PropagationPhase.CAPTURE)
        def on_key(ctrl, keyval, keycode, state):
            if keyval in (Gdk.KEY_Tab, Gdk.KEY_ISO_Left_Tab, Gdk.KEY_Down):
                cycle(1); return True
            if keyval == Gdk.KEY_Up:
                cycle(-1); return True
            return False
        keys.connect("key-pressed", on_key)
        win.add_controller(keys)

        # clicking the names cycles too
        click = Gtk.GestureClick()
        click.connect("pressed", lambda *a: cycle(1))
        session_lbl.add_controller(click)

        win.fullscreen(); win.present(); pw.grab_focus()

    app.connect("activate", activate)
    app.run([])


if __name__ == "__main__":
    main()

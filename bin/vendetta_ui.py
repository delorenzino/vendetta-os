"""✝ Vendetta OS — shared UI kit for the rice's windows.

  * theme()        live system colors (Noctalia on Quickshell writes them to ~/.config/noctalia/colors.json)
  * icon(name, …)  hand-drawn Vendetta line icons, all tinted with one color (no emoji)
  * strip_emoji()  remove emoji from text; install() strips them from every Gtk label / button / title

Import from any script in ~/.local/bin:  import vendetta_ui as vui
"""
import json
import os
import re

HOME = os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
CACHE = os.environ.get("XDG_CACHE_HOME") or os.path.join(HOME, ".cache")
COLORS = os.path.join(CFG, "noctalia", "colors.json")
META = os.path.join(CACHE, "noctalia-fastfetch-meta.env")


# ───────────────────────────── colors ─────────────────────────────
_theme_cache = {"mtime": None, "t": None}


def theme():
    """Cached by colors.json modification time (cheap to call per icon)."""
    try:
        mt = os.path.getmtime(COLORS)
    except OSError:
        mt = 0
    if _theme_cache["mtime"] != mt or _theme_cache["t"] is None:
        _theme_cache["t"], _theme_cache["mtime"] = _theme(), mt
    return dict(_theme_cache["t"])


def _theme():
    """{'primary','secondary','tertiary','surface','surface_variant','on_surface','on_surface_variant','outline','error'}
    Always the current system colors: Noctalia rewrites colors.json on every wallpaper / color change."""
    t = {"primary": "#ee2b4a", "secondary": "#ed6050", "tertiary": "#5af2d9", "surface": "#0d0406",
         "surface_variant": "#1d090d", "on_surface": "#f3e7e9", "on_surface_variant": "#e79da9",
         "outline": "#59212a", "error": "#ffcc00"}
    try:
        c = json.load(open(COLORS))
        for k, src in (("primary", "mPrimary"), ("secondary", "mSecondary"), ("tertiary", "mTertiary"),
                       ("surface", "mSurface"), ("surface_variant", "mSurfaceVariant"), ("on_surface", "mOnSurface"),
                       ("on_surface_variant", "mOnSurfaceVariant"), ("outline", "mOutline"), ("error", "mError")):
            if isinstance(c.get(src), str) and c[src].startswith("#"):
                t[k] = c[src][:7]
    except (OSError, ValueError):
        pass
    return t


def sync_meta():
    """Keep the old ~/.cache/noctalia-fastfetch-meta.env (read by older windows) on the live colors."""
    t = theme()
    vals = {}
    try:
        for line in open(META, encoding="utf-8"):
            if "=" in line:
                k, v = line.rstrip("\n").split("=", 1)
                vals[k.strip()] = v
    except OSError:
        pass
    new = dict(vals)
    new["PRIMARY_HEX"] = f'"{t["primary"]}"'
    new["SECONDARY_HEX"] = f'"{t["secondary"]}"'
    new["SURFACE_HEX"] = f'"{t["surface"]}"'
    if new != vals:
        try:
            os.makedirs(CACHE, exist_ok=True)
            with open(META + ".tmp", "w", encoding="utf-8") as f:
                f.write("".join(f"{k}={v}\n" for k, v in new.items()))
            os.replace(META + ".tmp", META)
        except OSError:
            pass


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hx(c):
    return "#%02x%02x%02x" % tuple(max(0, min(255, int(round(x)))) for x in c)


def mix(a, b, k):
    a, b = (rgb(a) if isinstance(a, str) else a), (rgb(b) if isinstance(b, str) else b)
    return hx(tuple(x + (y - x) * k for x, y in zip(a, b)))


# ───────────────────────────── icons ─────────────────────────────
# 24×24 line icons drawn for Vendetta OS: 1.8 px strokes, round ends, one color.
_P = {
    # navigation / actions
    "back": '<path d="M15 5l-7 7 7 7"/>',
    "next": '<path d="M9 5l7 7-7 7"/>',
    "plus": '<path d="M12 5v14M5 12h14"/>',
    "close": '<path d="M6 6l12 12M18 6L6 18"/>',
    "save": '<path d="M5 4h11l3 3v13H5z"/><path d="M8 4v5h7V4"/><rect x="8" y="13" width="8" height="5" rx="1"/>',
    "trash": '<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/><path d="M10 11v6M14 11v6"/>',
    "check": '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    "folder": '<path d="M3 6.5A1.5 1.5 0 014.5 5H9l2 2.5h8.5A1.5 1.5 0 0121 9v9a1.5 1.5 0 01-1.5 1.5h-15A1.5 1.5 0 013 18z"/>',
    # brand
    "cross": '<path d="M12 3v18M7 8.5h10"/><path d="M9.5 3h5M9.5 21h5" opacity=".55"/>',
    "customize": '<path d="M4 20l9.5-9.5"/><path d="M13.5 10.5l3-3a2.2 2.2 0 013.1 3.1l-3 3z"/>'
                 '<path d="M4 6h5M6.5 3.5v5M15 18h5M17.5 15.5v5" opacity=".7"/>',
    # system (outside)
    "wifi": '<path d="M3 9.5a13 13 0 0118 0M6 13a8 8 0 0112 0M9 16.4a3.6 3.6 0 016 0"/><circle cx="12" cy="19.3" r=".9" fill="currentColor"/>',
    "bluetooth": '<path d="M7 7.5l10 9-5 4.5V3l5 4.5-10 9"/>',
    "weather": '<path d="M7 18h10a4 4 0 00.6-7.95A5.5 5.5 0 006.6 11 3.5 3.5 0 007 18z"/><path d="M15.5 4.5v1.2M19.8 6.3l-.9.9M21.5 10.5h-1.2" opacity=".6"/>',
    "game": '<path d="M7 8h10a4 4 0 014 4v2.5a2.5 2.5 0 01-4.4 1.6L15 14H9l-1.6 2.1A2.5 2.5 0 013 14.5V12a4 4 0 014-4z"/>'
            '<path d="M8 10.5v3M6.5 12h3"/><circle cx="15.5" cy="11" r=".8" fill="currentColor"/><circle cx="17.5" cy="13" r=".8" fill="currentColor"/>',
    "auto": '<rect x="5" y="7" width="14" height="11" rx="3"/><path d="M12 3.5V7M9.5 12h.01M14.5 12h.01M10 15h4"/><path d="M3 11.5v3M21 11.5v3"/>',
    "drivers": '<rect x="6" y="6" width="12" height="12" rx="2"/><rect x="9.5" y="9.5" width="5" height="5" rx="1"/>'
               '<path d="M9 3v3M15 3v3M9 18v3M15 18v3M3 9h3M3 15h3M18 9h3M18 15h3"/>',
    "keys": '<rect x="3" y="6" width="18" height="12" rx="2.5"/><path d="M7 10h.01M10 10h.01M13 10h.01M16 10h.01M8 14h8"/>',
    "upload": '<path d="M12 15V4M7.5 8.5L12 4l4.5 4.5"/><path d="M5 14v4.5A1.5 1.5 0 006.5 20h11a1.5 1.5 0 001.5-1.5V14"/>',
    # modes
    "mode-normal": '<path d="M12 4v16M7.5 9h9"/>',
    "film": '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M7 5v14M17 5v14M3 9.5h4M3 14.5h4M17 9.5h4M17 14.5h4"/>',
    "night": '<path d="M19.5 14.5A7.5 7.5 0 119.5 4.5a6 6 0 0010 10z"/>',
    "focus": '<circle cx="12" cy="12" r="7.5"/><circle cx="12" cy="12" r="3.5"/><circle cx="12" cy="12" r=".9" fill="currentColor"/>',
    # wallpapers
    "wallpaper": '<rect x="3" y="5" width="18" height="14" rx="2.5"/><path d="M3.5 16.5l5-5 4 4 2.5-2.5 5.5 5"/><circle cx="16" cy="9" r="1.6"/>',
    "studio": '<path d="M5 19L15.5 8.5"/><path d="M14 7l3 3"/><path d="M18 3.5v3M16.5 5h3M7 4v2M6 5h2M19 15v2M18 16h2" opacity=".75"/>',
    "live": '<rect x="3" y="5" width="18" height="14" rx="2.5"/><path d="M10 9.2v5.6l4.8-2.8z"/>',
    "reel": '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="1.4"/><circle cx="12" cy="7" r="1.6"/>'
            '<circle cx="16.8" cy="13.6" r="1.6"/><circle cx="7.2" cy="13.6" r="1.6"/>',
    "add-wall": '<path d="M13 5H5.5A2.5 2.5 0 003 7.5v9A2.5 2.5 0 005.5 19h13a2.5 2.5 0 002.5-2.5V12"/><path d="M3.5 16l5-5 4 4"/>'
                '<path d="M18.5 3v6M15.5 6h6"/>',
    "daily": '<rect x="3.5" y="5" width="17" height="15" rx="2.5"/><path d="M3.5 9.5h17M8 3v4M16 3v4"/><path d="M8 13.5h3v3H8z"/>',
    "login": '<rect x="3" y="4" width="18" height="12" rx="2"/><path d="M8 20h8M12 16v4"/><rect x="9.5" y="9" width="5" height="4" rx="1"/>'
             '<path d="M10.5 9V7.8a1.5 1.5 0 013 0V9"/>',
    "intro": '<rect x="3" y="5" width="18" height="14" rx="2.5"/><path d="M12 8v8M9.5 10.5h5"/>',
    # look
    "style": '<circle cx="12" cy="12" r="1.5"/><path d="M10.30 9.06L7.70 4.55A8.6 8.6 0 0 1 16.30 4.55L13.70 9.06A3.4 3.4 0 0 0 10.30 9.06zM15.40 12.00L20.60 12.00A8.6 8.6 0 0 1 16.30 19.45L13.70 14.94A3.4 3.4 0 0 0 15.40 12.00zM10.30 14.94L7.70 19.45A8.6 8.6 0 0 1 3.40 12.00L8.60 12.00A3.4 3.4 0 0 0 10.30 14.94z"/>',
    "palette": '<path d="M12 3.5a8.5 8.5 0 100 17c1.2 0 1.8-.9 1.4-2a1.9 1.9 0 011.8-2.6h1.9a3.4 3.4 0 003.4-3.4c0-5-3.8-9-8.5-9z"/>'
               '<circle cx="7.6" cy="11.5" r="1.1"/><circle cx="10" cy="7.5" r="1.1"/><circle cx="14.6" cy="7.6" r="1.1"/>',
    "picker": '<path d="M14.5 5.5l4 4M17 3.5a2.1 2.1 0 013 3l-2 2-3-3z"/><path d="M15.5 8.5L6 18l-2.5.5L4 16l9.5-9.5"/>',
    "windows": '<rect x="3" y="4" width="18" height="16" rx="2.5"/><path d="M3 8.5h18"/><path d="M7 14l3-3M10 16.5l5-5" opacity=".6"/>',
    "opacity": '<path d="M12 3.5c3.5 4 6 7.4 6 10.5a6 6 0 01-12 0c0-3.1 2.5-6.5 6-10.5z"/><path d="M12 9v11" opacity=".55"/>'
               '<path d="M12 12.5l3.8-2.2M12 16l5-2.8" opacity=".55"/>',
    # widgets
    "bar": '<rect x="3" y="4" width="18" height="16" rx="2.5"/><path d="M3 9h18"/><path d="M6 6.5h3M15 6.5h3" />',
    "desk": '<rect x="3" y="4" width="18" height="13" rx="2.5"/><path d="M9 21h6M12 17v4"/><rect x="6" y="7" width="5" height="4" rx="1"/>'
            '<rect x="13" y="7" width="5" height="7" rx="1"/>',
    "move": '<path d="M12 3v18M3 12h18M12 3l-2.5 2.5M12 3l2.5 2.5M12 21l-2.5-2.5M12 21l2.5-2.5M3 12l2.5-2.5M3 12l2.5 2.5'
            'M21 12l-2.5-2.5M21 12l-2.5 2.5"/>',
    "eye": '<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z"/><circle cx="12" cy="12" r="3"/>',
    "layout": '<rect x="3" y="3.5" width="7.5" height="7.5" rx="1.5"/><rect x="13.5" y="3.5" width="7.5" height="4.5" rx="1.5"/>'
              '<rect x="13.5" y="11" width="7.5" height="9.5" rx="1.5"/><rect x="3" y="14" width="7.5" height="6.5" rx="1.5"/>',
    "clock": '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
    "media": '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="2.2"/><path d="M12 3.5a8.5 8.5 0 016 2.5" opacity=".55"/>',
    "wave": '<path d="M4 14v-4M8 17V7M12 20V4M16 16V8M20 13v-2"/>',
    "cpu": '<rect x="6" y="6" width="12" height="12" rx="2"/><path d="M9 3v3M15 3v3M9 18v3M15 18v3M3 9h3M3 15h3M18 9h3M18 15h3"/>'
           '<path d="M9.5 13.5l1.5-2 1.5 1.5 2-3" />',
    "temp": '<path d="M10 4.5a2 2 0 014 0v9.3a4 4 0 11-4 0z"/><path d="M12 10v6"/>',
    "uptime": '<path d="M12 3.5a8.5 8.5 0 108.5 8.5"/><path d="M12 7.5V12l3 2"/><path d="M17 3.5h3.5V7"/>',
    "ram": '<rect x="3" y="7" width="18" height="10" rx="1.5"/><path d="M7 10v4M11 10v4M15 10v4M6 17v2.5M18 17v2.5"/>',
    # settings
    "settings": '<circle cx="12" cy="12" r="3"/><path d="M12 2.8l1.6 2.4 2.8-.6.6 2.8 2.4 1.6-1.2 2.6 1.2 2.6-2.4 1.6-.6 2.8-2.8-.6L12 21.2'
                'l-1.6-2.4-2.8.6-.6-2.8-2.4-1.6L5.8 12 4.6 9.4 7 7.8l.6-2.8 2.8.6z"/>',
    "mouse": '<rect x="6.5" y="3" width="11" height="18" rx="5.5"/><path d="M12 3v6.5M6.5 9.5h11" opacity=".6"/>',
    "keyboard": '<rect x="2.5" y="6" width="19" height="12" rx="2"/><path d="M6 9.5h.01M9 9.5h.01M12 9.5h.01M15 9.5h.01M18 9.5h.01'
                'M6.5 12.5h.01M17.5 12.5h.01M8 15h8"/>',
    "language": '<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c2.5 2.6 3.5 5.5 3.5 8.5s-1 5.9-3.5 8.5'
                'c-2.5-2.6-3.5-5.5-3.5-8.5s1-5.9 3.5-8.5z"/>',
    "panel": '<rect x="3" y="4" width="18" height="16" rx="2.5"/><path d="M3 8h18"/><circle cx="7.5" cy="14" r="2"/>'
             '<path d="M12 13h6M12 16h4"/>',
    "power": '<path d="M12 3.5V12"/><path d="M7.2 6.5a7.5 7.5 0 109.6 0"/>',
    "music": '<path d="M9 18V5.5l11-2V16"/><circle cx="6.5" cy="18" r="2.5"/><circle cx="17.5" cy="16" r="2.5"/>',
    # system / games (2)
    "sound": '<path d="M4 9.5h3.5L12 5.5v13l-4.5-4H4z"/><path d="M15.5 9a4 4 0 010 6M18 6.5a7.5 7.5 0 010 11"/>',
    "display": '<rect x="3" y="4.5" width="18" height="12" rx="2"/><path d="M8.5 20h7M12 16.5V20"/><path d="M12 8v5M9.5 10.5h5" opacity=".55"/>',
    "bell": '<path d="M6 16.5V11a6 6 0 0112 0v5.5l1.5 2h-15z"/><path d="M10 20.5a2 2 0 004 0"/>',
    "dnd": '<path d="M6 16.5V11a6 6 0 019.6-4.8M18 11v5.5l1.5 2H8"/><path d="M10 20.5a2 2 0 004 0M4 4l16 16"/>',
    "sleep": '<path d="M17.5 15.5A6.5 6.5 0 118.5 6.5a5 5 0 009 9z"/><path d="M14 3.5h4l-4 4h4" opacity=".7"/>',
    "pulse": '<path d="M3 12h4l2-5 4 10 2-5h6"/>',
    "chart": '<path d="M4 20V4M4 20h16"/><path d="M8 16v-4M12 16V8M16 16v-6" />',
    "info": '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5.5"/><circle cx="12" cy="7.8" r=".9" fill="currentColor"/>',
    "lock": '<rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8 10.5V8a4 4 0 018 0v2.5"/><path d="M12 14.5v2"/>',
    "screenshot": '<path d="M4 8V5.5A1.5 1.5 0 015.5 4H8M16 4h2.5A1.5 1.5 0 0120 5.5V8M20 16v2.5a1.5 1.5 0 01-1.5 1.5H16M8 20H5.5A1.5 1.5 0 014 18.5V16"/><circle cx="12" cy="12" r="3"/>',
    "store": '<circle cx="12" cy="12" r="8.5"/><circle cx="15" cy="9.5" r="2.2"/><path d="M13.2 11l-4.4 3.2"/><circle cx="8.5" cy="14.5" r="1.6"/>',
    "joystick": '<path d="M5 20h14l-1.5-5h-11z"/><path d="M12 15V8"/><circle cx="12" cy="6" r="2.5"/><path d="M8.5 17.5h1" />',
    "shield": '<path d="M12 3.5l7 2.5v5.5c0 4.3-3 7.6-7 9-4-1.4-7-4.7-7-9V6z"/><path d="M9 12l2 2 4-4.5"/>',
    "gpu": '<rect x="2.5" y="7" width="19" height="10" rx="2"/><circle cx="9" cy="12" r="2.8"/><path d="M14.5 10.5h4M14.5 13.5h4M5 17v2.5M9 17v2.5"/>',
    "terminal": '<rect x="3" y="4.5" width="18" height="15" rx="2.5"/><path d="M7 10l3 2.5L7 15M12.5 15.5h4.5"/>',
    "download": '<path d="M12 4v11M7.5 10.5L12 15l4.5-4.5"/><path d="M5 15v3.5A1.5 1.5 0 006.5 20h11a1.5 1.5 0 001.5-1.5V15"/>',
    "system": '<rect x="3" y="3.5" width="18" height="12.5" rx="2"/><path d="M8.5 20.5h7M12 16v4.5"/><path d="M7 12.5l2.5-3 2.5 2 2.5-3.5 2.5 2" />',
}

_SVG = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="{s}" height="{s}" fill="none" '
        'stroke="{c}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" color="{c}">{p}</svg>')
_cache = {}


def svg(name, color=None, size=24):
    color = color or theme()["primary"]
    body = _P.get(name, _P["cross"]).replace("currentColor", color)
    return _SVG.format(s=size, c=color, p=body)


def texture(name, color=None, size=24):
    """Gdk.Texture of an icon (needs Gtk/Gdk 4 already imported by the caller)."""
    from gi.repository import Gdk, GdkPixbuf
    color = color or theme()["primary"]
    key = (name, color, size)
    if key not in _cache:
        loader = GdkPixbuf.PixbufLoader.new_with_type("svg")
        loader.set_size(size, size)
        loader.write(svg(name, color, size * 2).encode())
        loader.close()
        _cache[key] = Gdk.Texture.new_for_pixbuf(loader.get_pixbuf())
    return _cache[key]


def icon(name, size=24, color=None):
    """A Gtk.Image with a Vendetta icon."""
    from gi.repository import Gtk
    img = Gtk.Image.new_from_paintable(texture(name, color, size))
    img.set_pixel_size(size)
    img.add_css_class("vicon")
    return img


def names():
    return sorted(_P)


# ───────────────────────────── emoji ─────────────────────────────
_EMOJI = re.compile("[\U0001F000-\U0001FAFF\u2600-\u27BF\u2B00-\u2BFF\u2300-\u23FF\u25A0-\u25FF"
                    "\uFE0F\u200D\u20E3]+")
KEEP = "✝"  # the Vendetta cross is ours, not an emoji


def strip_emoji(text):
    if not isinstance(text, str) or not _EMOJI.search(text):
        return text
    out = KEEP.join(_EMOJI.sub("", p) for p in text.split(KEEP))
    out = re.sub(r"(?<=\S)[ \t]{3,}(?=\S)", "  ", out)
    out = re.sub(r"(^|\n)[ \t\u00b7\u2014\-\u2013]+(?=\S)", r"\1", out)
    return out.strip()


def install():
    """Call right after `from gi.repository import Gtk`: every label / button / window title loses its emoji,
    and the old color file is synced to the live system colors."""
    sync_meta()
    try:
        from gi.repository import Gtk
    except ImportError:
        return
    if getattr(Gtk, "_vendetta_noemoji", False):
        return
    Gtk._vendetta_noemoji = True

    def wrap(cls, meth):
        orig = getattr(cls, meth, None)
        if not orig:
            return

        def f(self, text, *a, **k):
            return orig(self, strip_emoji(text), *a, **k)
        setattr(cls, meth, f)

    for cls, meths in ((Gtk.Label, ("set_label", "set_text", "set_markup")), (Gtk.Button, ("set_label",)),
                       (Gtk.Window, ("set_title",)), (Gtk.CheckButton, ("set_label",)),
                       (Gtk.ToggleButton, ("set_label",)), (Gtk.Expander, ("set_label",)),
                       (Gtk.Frame, ("set_label",)), (Gtk.Entry, ("set_placeholder_text",))):
        for m in meths:
            wrap(cls, m)
    for cls in (Gtk.Label, Gtk.Button, Gtk.Window, Gtk.CheckButton, Gtk.ToggleButton, Gtk.Frame, Gtk.Expander):
        orig_init = cls.__init__

        def init(self, *a, _o=orig_init, **k):
            for key in ("label", "title"):
                if key in k:
                    k[key] = strip_emoji(k[key])
            _o(self, *a, **k)
        cls.__init__ = init
    for cls, fn in ((Gtk.Label, "new"), (Gtk.Button, "new_with_label"), (Gtk.CheckButton, "new_with_label"),
                    (Gtk.ToggleButton, "new_with_label")):
        orig = getattr(cls, fn, None)
        if orig:
            setattr(cls, fn, staticmethod(lambda text=None, _o=orig: _o(strip_emoji(text))))
    try:  # combo / dropdown entries
        orig_sl = Gtk.StringList.new
        Gtk.StringList.new = staticmethod(lambda items, _o=orig_sl: _o([strip_emoji(i) for i in (items or [])]))
        orig_app = Gtk.StringList.append
        Gtk.StringList.append = lambda self, s, _o=orig_app: _o(self, strip_emoji(s))
    except AttributeError:
        pass

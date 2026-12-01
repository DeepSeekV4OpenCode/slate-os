"""URL normalisation for Slate's URL bar.

Kept dependency-free so it can be unit-tested without GTK or WebKit.
"""

import re

_SCHEME = re.compile(r"^([a-zA-Z][a-zA-Z0-9+.\-]*):")

# Schemes we pass through untouched. Anything else that looks like
# "host:port" gets an https:// prefix instead of being mistaken for a scheme.
_KNOWN_SCHEMES = {
    "http",
    "https",
    "file",
    "ftp",
    "ftps",
    "about",
    "data",
    "view-source",
    "blob",
    "mailto",
    "tel",
}


def normalize_url(text):
    """Turn whatever the user typed into something WebKit can load.

    Returns None for empty input.
    """
    if text is None:
        return None
    text = text.strip()
    if not text:
        return None

    match = _SCHEME.match(text)
    if match:
        scheme = match.group(1).lower()
        if scheme in _KNOWN_SCHEMES or "://" in text:
            return text

    if text.startswith("//"):
        return "https:" + text

    return "https://" + text

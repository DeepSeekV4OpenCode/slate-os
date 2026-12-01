import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(
    0, os.path.join(HERE, "..", "overlay", "usr", "local", "lib", "slate")
)

from uri import normalize_url  # noqa: E402


class NormalizeUrlTests(unittest.TestCase):
    def test_bare_host_gets_https(self):
        self.assertEqual(normalize_url("example.com"), "https://example.com")

    def test_path_is_preserved(self):
        self.assertEqual(
            normalize_url("example.com/a?b=c#d"), "https://example.com/a?b=c#d"
        )

    def test_whitespace_is_trimmed(self):
        self.assertEqual(
            normalize_url("  https://example.com/x  "), "https://example.com/x"
        )

    def test_http_is_untouched(self):
        self.assertEqual(normalize_url("http://example.com"), "http://example.com")

    def test_file_scheme_is_untouched(self):
        self.assertEqual(normalize_url("file:///tmp/x.html"), "file:///tmp/x.html")

    def test_about_is_untouched(self):
        self.assertEqual(normalize_url("about:blank"), "about:blank")

    def test_localhost_with_port_is_not_a_scheme(self):
        self.assertEqual(
            normalize_url("localhost:8080"), "https://localhost:8080"
        )

    def test_scheme_relative(self):
        self.assertEqual(normalize_url("//example.com/x"), "https://example.com/x")

    def test_empty(self):
        self.assertIsNone(normalize_url(""))
        self.assertIsNone(normalize_url("   "))
        self.assertIsNone(normalize_url(None))

    def test_unknown_scheme_with_slashes_passes_through(self):
        self.assertEqual(normalize_url("gemini://x"), "gemini://x")

    def test_mailto(self):
        self.assertEqual(normalize_url("mailto:a@b.c"), "mailto:a@b.c")

    def test_uppercase_scheme(self):
        self.assertEqual(normalize_url("HTTPS://Example.COM"), "HTTPS://Example.COM")


if __name__ == "__main__":
    unittest.main()

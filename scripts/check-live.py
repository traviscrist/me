"""Compare Cloudflare's public responses with the current production build."""

from pathlib import Path
import unittest
from urllib.request import Request, urlopen

PUBLIC = Path(__file__).resolve().parents[1] / "public"
HOME = "https://traviscrist.com/"


class PublicSite(unittest.TestCase):
    def check_page(self, request, filename, media_type):
        with urlopen(request, timeout=15) as response:
            self.assertEqual(response.status, 200)
            self.assertEqual(response.headers.get_content_type(), media_type)
            expected = (PUBLIC / filename).read_bytes() if request.get_method() != "HEAD" else b""
            # Don't print an injected script or its site token on failure.
            self.assertTrue(response.read() == expected, f"Unexpected body for {filename}")

    def test_html_without_injected_scripts(self):
        # Isolate HTML transformations from filtering of default urllib clients.
        headers = {"Accept": "text/html", "User-Agent": "TravisCristSiteCheck/1.0"}
        self.check_page(Request(HOME, headers=headers), "index.html", "text/html")

    def test_default_urllib(self):
        for url, method in [(HOME, "GET"), (HOME, "HEAD"), ("https://www.traviscrist.com/", "GET")]:
            with self.subTest(url=url, method=method):
                self.check_page(Request(url, method=method), "index.html", "text/html")

    def test_markdown(self):
        for url in [HOME, HOME + "index.md"]:
            with self.subTest(url=url):
                request = Request(url, headers={"Accept": "text/markdown"})
                self.check_page(request, "index.md", "text/markdown")


if __name__ == "__main__":
    unittest.main()

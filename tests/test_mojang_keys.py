import io
import unittest
from unittest.mock import patch
from urllib.error import HTTPError
from urllib.request import build_opener, ProxyHandler

import mojang_keys as keys


class ConnectionTests(unittest.TestCase):
    def test_direct(self):
        with patch.object(
            keys, "getproxies", return_value={}
        ), keys.key_connection() as flags:
            self.assertEqual(flags, [])

    @patch.object(keys, "getproxies", return_value={"https": "http://localhost:8080"})
    @patch.object(keys, "proxy_bypass", return_value=False)
    def test_fixed_endpoint(self, bypass, proxies):
        client = build_opener(ProxyHandler({}))
        body = b'{"profilePropertyKeys":[{"publicKey":"a"}],"playerCertificateKeys":[{"publicKey":"b"}]}'
        with patch.object(
            keys, "urlopen", return_value=io.BytesIO(body)
        ) as upstream, keys.key_connection() as flags:
            host = flags[-1].split("=", 1)[1]
            with self.assertRaises(HTTPError) as error:
                client.open(host + "/other", timeout=3)
            self.assertEqual(error.exception.code, 404)
            upstream.assert_not_called()
            with client.open(host + "/publickeys", timeout=3) as response:
                self.assertEqual(response.read(), body)
            upstream.assert_called_once_with(
                "https://api.minecraftservices.com/publickeys", timeout=12
            )


if __name__ == "__main__":
    unittest.main()

"""Local stand-in for the Gnani API, for testing only. It is NOT Gnani."""
import io
import json
import wave
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def silence() -> bytes:
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(22050); w.writeframes(b"\0\0" * 4410)
    return buf.getvalue()


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers["Content-Length"]))
        if self.path == "/stt/v3":
            assert b"RIFF" in body and self.headers["X-API-Key-ID"]
            out, kind = json.dumps({"success": True, "transcript": "I have chest pain"}).encode(), "application/json"
        else:
            out, kind = silence(), "audio/wav"
        self.send_response(200)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(out)))
        self.end_headers()
        self.wfile.write(out)


if __name__ == "__main__":
    ThreadingHTTPServer(("127.0.0.1", 8899), Handler).serve_forever()

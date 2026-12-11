// A pass-through proxy in front of serve-sim (127.0.0.1:3200), for `tailscale serve --https=8443`.
// It changes one thing: the preview page gets a script that lets the browser decode the H.264
// stream in software when it has no hardware decoder. serve-sim asks for
// hardwareAcceleration "prefer-hardware"; Chrome on jay-omarchy (NVIDIA, no VA-API) refuses that,
// so the page fell back to MJPEG, which flickers when the screen changes fast.
// Every other request, the streams and the WebSockets go through as they are, headers included,
// so serve-sim still sees a proxied client and still asks for its token.
import http from "node:http";
import net from "node:net";

const LISTEN = 3201;
const TARGET = { host: "127.0.0.1", port: 3200 };

const FIX = `<script>(() => {
  if (!globalThis.VideoDecoder) return;
  const soft = (o) => (o && o.hardwareAcceleration === "prefer-hardware" ? { ...o, hardwareAcceleration: "no-preference" } : o);
  const configure = VideoDecoder.prototype.configure;
  VideoDecoder.prototype.configure = function (o) { return configure.call(this, soft(o)); };
  const supported = VideoDecoder.isConfigSupported;
  VideoDecoder.isConfigSupported = function (o) { return supported.call(this, soft(o)); };
})();</script>`;

const isPage = (req) => req.method === "GET" && (req.url === "/" || req.url.startsWith("/?") || req.url.startsWith("/#"));

http
  .createServer((req, res) => {
    const page = isPage(req);
    const headers = { ...req.headers };
    if (page) delete headers["accept-encoding"]; // the page must come back as plain text to edit it
    const up = http.request({ ...TARGET, method: req.method, path: req.url, headers }, (upRes) => {
      const type = upRes.headers["content-type"] ?? "";
      if (!page || upRes.statusCode !== 200 || !type.startsWith("text/html")) {
        res.writeHead(upRes.statusCode, upRes.headers);
        upRes.pipe(res);
        return;
      }
      const chunks = [];
      upRes.on("data", (c) => chunks.push(c));
      upRes.on("end", () => {
        const html = Buffer.concat(chunks).toString("utf8").replace("<head>", `<head>${FIX}`);
        const out = { ...upRes.headers, "content-length": Buffer.byteLength(html) };
        delete out["transfer-encoding"];
        res.writeHead(200, out);
        res.end(html);
      });
    });
    up.on("error", () => {
      if (!res.headersSent) res.writeHead(502, { "content-type": "text/plain" });
      res.end("serve-sim is not running");
    });
    req.pipe(up);
    // A viewer that leaves must close its stream to serve-sim too: else serve-sim keeps an H.264
    // encoder for it, and after a few dozen the Mac has no encoder left for anyone.
    res.on("close", () => up.destroy());
  })
  .on("upgrade", (req, socket, head) => {
    // A WebSocket: send the request as it came, then join the two sockets.
    const up = net.connect(TARGET.port, TARGET.host, () => {
      const lines = [`${req.method} ${req.url} HTTP/1.1`];
      for (let i = 0; i < req.rawHeaders.length; i += 2) lines.push(`${req.rawHeaders[i]}: ${req.rawHeaders[i + 1]}`);
      up.write(`${lines.join("\r\n")}\r\n\r\n`);
      if (head?.length) up.write(head);
      up.pipe(socket).pipe(up);
    });
    const close = () => {
      up.destroy();
      socket.destroy();
    };
    up.on("error", close);
    socket.on("error", close);
  })
  .listen(LISTEN, "127.0.0.1");

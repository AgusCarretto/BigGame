// Servidor estático mínimo para probar el export web en local (sin dependencias).
//
//   node tools/serve_web.mjs [puerto]        (por defecto 8060)
//
// Sirve build/web/ en toda la red local (0.0.0.0) para probar desde el celular: imprime la URL con la IP
// de la PC. El export no usa threads (preset Web: thread_support=false), así que no hacen falta los headers
// COOP/COEP ni SharedArrayBuffer: anda por HTTP en la red local y en itch.io.
import { createServer } from "node:http";
import { networkInterfaces } from "node:os";
import { readFile, stat } from "node:fs/promises";
import { extname, join, normalize, resolve, sep } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(fileURLToPath(new URL("../build/web/", import.meta.url)));
const port = Number(process.argv[2] ?? 8060);

const mime = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".wasm": "application/wasm",
  ".pck": "application/octet-stream",
  ".png": "image/png",
  ".svg": "image/svg+xml",
  ".json": "application/json",
  ".ttf": "font/ttf",
  ".txt": "text/plain; charset=utf-8",
};

const server = createServer(async (req, res) => {
  try {
    const urlPath = decodeURIComponent(new URL(req.url, "http://localhost").pathname);
    const file = normalize(join(root, urlPath === "/" ? "index.html" : urlPath));
    if (file !== root && !file.startsWith(root + sep)) {
      res.writeHead(403).end("403");
      return;
    }
    const info = await stat(file);
    if (!info.isFile()) throw new Error("no es un archivo");
    const body = await readFile(file);
    res.writeHead(200, {
      "Content-Type": mime[extname(file)] ?? "application/octet-stream",
      "Content-Length": body.length,
      "Cache-Control": "no-store",
    });
    res.end(body);
  } catch {
    res.writeHead(404).end("404");
  }
});

server.listen(port, "0.0.0.0", () => {
  console.log(`Sirviendo ${root}`);
  console.log(`En esta PC:   http://127.0.0.1:${port}/`);
  const ips = Object.values(networkInterfaces()).flat()
    .filter((a) => a && a.family === "IPv4" && !a.internal)
    .map((a) => a.address);
  for (const ip of ips) console.log(`En el celular (misma red Wi-Fi): http://${ip}:${port}/`);
  if (!ips.length) console.log("No encontré una IP de red local: ¿la PC está conectada a la red?");
  console.log("Si el celular no conecta, permití Node en el firewall de Windows (red privada). Ctrl+C para frenar.");
});
